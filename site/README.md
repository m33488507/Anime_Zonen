# Clash / Mihomo config builder

This is a static, browser-only tool published with GitHub Pages. It generates a downloadable Mihomo YAML file for VLESS, VMess, Trojan, or Shadowsocks nodes. Form values stay in the browser and are not sent to a server.

The generated file only works with valid connection details for an existing proxy node. GitHub Pages cannot run PasarGuard, Xray, Mihomo, or other backend services.

The Pages workflow publishes this directory on pushes to `main`. Enable **Settings → Pages → Build and deployment → GitHub Actions** once for the repository.
