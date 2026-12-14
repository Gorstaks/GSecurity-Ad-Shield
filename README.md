# GSecurity Ad Shield

A Chrome (Manifest V3) extension that blocks ads, trackers, and adult ad networks using `declarativeNetRequest`, with targeted fixes so YouTube embeds on forums keep working and normal video playback isn't broken.

## Features
- Network-level ad and tracker blocking via `declarativeNetRequest` (ruleset in `rules.json`)
- Cosmetic filtering injected at `document_start` across all sites (`content-cosmetic.js`)
- YouTube-specific handling to protect embeds and keep playback working (`content.js`)
- Per-site tuning for Reddit, Facebook, Twitter/X, Instagram, LinkedIn, Twitch, TikTok, major news sites, Fandom/Wikia, Pinterest, and TeamOS (`content-sites.js`)
- Generic fallback for all other sites (`content-generic.js`)
- **ClickFix / fake-CAPTCHA protection** (`guard-main.js`): refuses programmatic clipboard writes containing command payloads (`mshta`, `powershell -enc`, hidden-window PowerShell, `certutil -urlcache`, download-and-execute one-liners and similar). Download-and-execute one-liners stay allowed on well-known developer sites such as GitHub and Microsoft Learn.
- **Crypto-miner protection**: blocks known miner and pool hosts (DNR), stratum WebSocket traffic, and WebAssembly modules carrying mining signatures
- **Local-network probing block**: public sites cannot request `localhost`/loopback services (a small allowlist of common local-agent sites is excluded). LAN ranges are untouched.
- **Third-party script allowlist** (`allowlist.js`): a third-party script is blocked unless its host is on the allowlist (public library CDNs, captcha, payments, sign-in, video, maps, and asset hosts of large sites). Scripts from the page's own site are never blocked. Ad, analytics and tag-manager hosts are deliberately not on the list. Set `SCRIPT_ALLOWLIST_ENABLED = false` to turn the policy off, or add hosts to `SCRIPT_ALLOWLIST` if a site breaks.
- **Throwaway-TLD policy**: third-party scripts and frames from abused TLDs (`.top`, `.click`, `.zip`, ...) are blocked
- Blocks `window.open()` calls made without a user gesture
- **Malware and phishing hosts** (`threats.json`): built from malware-filter's urlhaus-filter and phishing-filter host lists (gitlab.com/malware-filter). Blocked in every context, including direct navigation.
- **Extended ad/tracker list** (`adlist.json`): the PiHole Full domain list (EasyList, EasyPrivacy, AdGuard Base, whole-domain rules only). Blocked only as third-party subresources, so a listed site still loads when visited directly.
- **Privacy**: Global Privacy Control (`Sec-GPC` header and `navigator.globalPrivacyControl`), tracking parameters (`utm_*`, `fbclid`, `gclid`, `msclkid`, ...) stripped from navigations, third-party `sendBeacon` and `<a ping>` blocked
- **Scareware guards**: `beforeunload` traps, fullscreen, pointer lock, keyboard lock and push subscriptions only work after the user has interacted with the page. Punycode (look-alike) domains show a warning.
- Lightweight: no background polling, no remote code

## Requirements
- Chromium-based browser (Chrome, Brave, or Edge), **version 114 or newer** (set in `manifest.json` as `minimum_chrome_version`)

## Installation

### Chrome Web Store (recommended)
[Get it on the Chrome Web Store](https://chromewebstore.google.com/detail/gsecurity-ad-shield/hhpmmmfnjckeffhaafpjmioogcbclbof)

Updates are delivered automatically through the Web Store.

### Enterprise / managed deployment
Use `Install.reg` to force-install the extension via policy on Chrome, Brave, and Edge. It points the browser at the Chrome Web Store update service using the extension ID `hhpmmmfnjckeffhaafpjmioogcbclbof`. It also sets low-risk hardening policies: enhanced Safe Browsing, no site notifications, no sideloaded extensions, and no WebRTC local-IP leak.

`Hardening-Strict.reg` is optional. It turns off the JavaScript JIT compiler (and enables Edge Enhanced Security Mode), which removes most JS-engine exploit chains at the cost of speed on heavy web apps.

### Load unpacked (development)
1. Clone the repository:
   ```bash
   git clone https://github.com/Gorstaks/GSecurity-Ad-Shield.git
   ```
2. Open `chrome://extensions/`
3. Enable **Developer mode**
4. Click **Load unpacked** and select the project folder

## Building a release
`Build.ps1` bumps the version in `manifest.json`, assembles the package, and (if a Chromium browser is available) produces a signed `.crx`:

```powershell
.\Build.ps1 -Version 1.9.0
```

Artifacts are written to `dist/` and copied to `releases/<version>/`.

## Project layout
- `manifest.json` â€” MV3 manifest
- `rules.json` â€” declarativeNetRequest blocking rules
- `threats.json` - malware/phishing host ruleset
- `adlist.json` - extended ad/tracker ruleset (from `..\Pihole\Domains-Full.txt`)
- `background.js` â€” service worker
- `allowlist.js` - third-party script allowlist (loaded by `background.js`)
- `content-cosmetic.js` â€” global cosmetic filtering
- `content.js` â€” YouTube handling
- `content-sites.js` â€” per-site tuning
- `content-generic.js` â€” fallback for all other sites
- `main-world.js` â€” main-world injected helper
- `guard-main.js` - main-world guard (ClickFix clipboard, miners, popups)
- `Hardening-Strict.reg` - optional JIT-off policy
- `icons/` â€” extension icons

## Legal
THIS SOFTWARE IS PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED. USE AT YOUR OWN RISK.

## Release and build dependencies

- **Dependencies:** PowerShell on Windows and the Chrome extension source files in this repository. No compiler, package manager, or API key is required for the release ZIP.
- **Version:** update the `version` field in `manifest.json`.
- **Build:** run `./Build.ps1 -SkipCrx` from PowerShell at the repository root to produce the distributable ZIP under `dist`.
- **Publish manually:** authenticate `gh` with `gh auth login`, then run `gh release create v<VERSION> <path-to-release.zip> --title "GSecurity Ad Shield <VERSION>" --generate-notes`; alternatively create the tag/release in GitHub and upload the ZIP. Pushing code does not build or publish a release. Chrome Web Store publishing is separate and requires store credentials.
