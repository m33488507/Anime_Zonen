# VPS deployment

On the Ubuntu VPS, allow inbound TCP ports 80 and 443 in the provider firewall. Then open the provider's web console as `root` and run:

```bash
curl -fsSLo /root/install-pasarguard.sh https://raw.githubusercontent.com/m33488507/Anime_Zonen/main/deploy/install-vps.sh
bash /root/install-pasarguard.sh
```

The installer stores the database and configuration under `/var/lib/pasarguard`, serves the dashboard through Caddy with HTTPS, and prints the initial admin password once. Save that password securely. The free `sslip.io` hostname depends on its public DNS service.
