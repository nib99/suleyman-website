# SUSE / SULEYMAN PWA

## Files
- `index.html` — original website with PWA metadata, install prompt, and service-worker registration added.
- `manifest.json` — install identity and display settings.
- `sw.js` — app-shell caching and offline navigation fallback. Supabase/API/auth traffic is deliberately not cached.
- `offline.html` — offline fallback page.
- `icons/` — generated 192px and 512px app icons.

## Deploy
Upload the CONTENTS of this folder to the website's public root so that these URLs work:
- `/index.html`
- `/manifest.json`
- `/sw.js`
- `/offline.html`
- `/icons/icon-192.png`
- `/icons/icon-512.png`

The site must be served over HTTPS (or localhost). If deploying to a subfolder, keep the folder structure and relative paths together.

## Install on Android
1. Open the deployed HTTPS website in Chrome.
2. Refresh the page and wait a few seconds.
3. Tap the `Install SUSE app` button if Chrome displays it; otherwise tap Chrome's ⋮ menu.
4. Choose `Install app` or `Add to Home screen`, then confirm.

## Important limitations
- The uploaded source was a single HTML file. Referenced `_assets/MAHcndq9ttM/1` image assets were not included, so those original portrait/logo images may still need to be uploaded alongside the site.
- Supabase login, contact submission, and live content editing still require internet access. The PWA shell/offline fallback does not make those backend functions offline-capable.
- This package has not been deployed to your domain, so installation on your phone cannot be confirmed until you upload it to an HTTPS host.
