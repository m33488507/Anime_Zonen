#!/usr/bin/env bash
set -Eeuo pipefail

DOMAIN="13-140-210-107.sslip.io"
ENV_FILE="/etc/pasarguard/.env"
CADDYFILE="/etc/caddy/Caddyfile"
PASSWORD_FILE="/root/pasarguard-initial-admin.txt"
ADMIN_PASSWORD=""

if [[ "${EUID}" -ne 0 ]]; then
    echo "Run this installer as root." >&2
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y docker.io ca-certificates curl openssl
elif ! command -v curl >/dev/null 2>&1 || ! command -v openssl >/dev/null 2>&1; then
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y ca-certificates curl openssl
fi

if ! docker info >/dev/null 2>&1; then
    systemctl enable --now docker
fi

mkdir -p /var/lib/pasarguard /etc/pasarguard /etc/caddy
chmod 700 /etc/pasarguard

if [[ ! -f "${ENV_FILE}" ]]; then
    ADMIN_PASSWORD="$(openssl rand -hex 24)"
    umask 077
    printf 'username=admin\npassword=%s\n' "${ADMIN_PASSWORD}" >"${PASSWORD_FILE}"
    cat >"${ENV_FILE}" <<EOF
UVICORN_HOST=127.0.0.1
UVICORN_PORT=8000
UVICORN_PROXY_HEADERS=true
UVICORN_FORWARDED_ALLOW_IPS=127.0.0.1
SQLALCHEMY_DATABASE_URL=sqlite+aiosqlite:////var/lib/pasarguard/db.sqlite3
DASHBOARD_PATH=/dashboard/
VITE_BASE_API=/
ALLOWED_ORIGINS=https://${DOMAIN}
SUDO_USERNAME=admin
SUDO_PASSWORD=${ADMIN_PASSWORD}
EOF
    chmod 600 "${ENV_FILE}"
fi

if [[ ! -f "${CADDYFILE}" ]]; then
    cat >"${CADDYFILE}" <<EOF
${DOMAIN} {
    encode gzip
    reverse_proxy 127.0.0.1:8000
}
EOF
elif ! grep -Fq "${DOMAIN}" "${CADDYFILE}"; then
    echo "A different Caddy configuration already exists at ${CADDYFILE}; leaving it unchanged." >&2
    exit 1
fi

if command -v ufw >/dev/null 2>&1 && ufw status 2>/dev/null | grep -q "Status: active"; then
    ufw allow 22/tcp
    ufw allow 80/tcp
    ufw allow 443/tcp
fi

if ! docker container inspect pasarguard >/dev/null 2>&1; then
    docker run -d \
        --name pasarguard \
        --restart unless-stopped \
        --network host \
        --env-file "${ENV_FILE}" \
        -v /var/lib/pasarguard:/var/lib/pasarguard \
        pasarguard/panel:latest
else
    docker start pasarguard >/dev/null
fi

if ! docker container inspect pasarguard-caddy >/dev/null 2>&1; then
    docker run -d \
        --name pasarguard-caddy \
        --restart unless-stopped \
        --network host \
        -v "${CADDYFILE}:/etc/caddy/Caddyfile:ro" \
        -v pasarguard_caddy_data:/data \
        -v pasarguard_caddy_config:/config \
        caddy:2
else
    docker start pasarguard-caddy >/dev/null
fi

echo "Waiting for HTTPS at https://${DOMAIN}/dashboard/ ..."
for _ in $(seq 1 60); do
    if curl --silent --show-error --fail --max-time 5 \
        --resolve "${DOMAIN}:443:127.0.0.1" \
        "https://${DOMAIN}/dashboard/" >/dev/null 2>&1; then
        echo "PasarGuard is available at https://${DOMAIN}/dashboard/"
        if [[ -f "${PASSWORD_FILE}" ]]; then
            if [[ "${PASARGUARD_QUIET:-false}" == "true" ]]; then
                echo "Initial credentials saved to ${PASSWORD_FILE} on the VPS."
            else
                echo "Initial credentials:"
                cat "${PASSWORD_FILE}"
                echo "Save this password now; it is stored only on this server."
                rm -f "${PASSWORD_FILE}"
            fi
        fi
        if [[ -f /root/.ssh/authorized_keys ]]; then
            sed -i '/ pasarguard-deploy-session$/d' /root/.ssh/authorized_keys
        fi
        exit 0
    fi
    sleep 2
done

echo "The containers are running, but HTTPS did not become ready." >&2
echo "Allow inbound TCP ports 80 and 443 in the VPS provider firewall, then rerun this installer." >&2
docker logs --tail 30 pasarguard-caddy >&2 || true
exit 1
