# Clash / Mihomo config builder

This is a static, browser-only tool published with GitHub Pages. It generates a downloadable Mihomo YAML file for VLESS, VMess, Trojan, or Shadowsocks nodes. Form values stay in the browser and are not sent to a server.

The generated file only works with valid connection details for an existing proxy node. GitHub Pages cannot run PasarGuard, Xray, Mihomo, or other backend services.

The interface supports Telegram Mini Apps. To launch it through a bot, create a bot with [@BotFather](https://t.me/BotFather), then set its menu button or Mini App URL to the published Pages URL. Never add a bot token to this repository or the web page.

The Pages workflow publishes this directory on pushes to `main`. Enable **Settings → Pages → Build and deployment → GitHub Actions** once for the repository. The Mini App cannot be opened in Telegram until Pages is enabled and the site is live over HTTPS.
