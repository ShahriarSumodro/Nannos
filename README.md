# Nannos

A tiny desk robot with a living face, a companion app and a shop website.

| Part | Folder | Stack | Live |
|---|---|---|---|
| Website, shop, accounts, admin, API | `apps/web` | Next.js 16 on Cloudflare Workers (OpenNext) + D1 | https://nannos-web.noteeveryday.workers.dev |
| Companion app (Android, iOS, web preview) | `apps/mobile` | Flutter | Web preview: https://nannos-app.noteeveryday.workers.dev · Android APK: https://nannos-web.noteeveryday.workers.dev/download |
| Robot firmware | `firmware` | ESP32-S3, Arduino + PlatformIO | — |
| Hardware notes | `hardware` | BOM, pin map, PCB plan | — |
| BLE protocol | `docs/protocol.md` | — | — |

Everything runs on free plans: Cloudflare Workers + D1 (website, API, app preview, APK hosting).

## How the pieces connect

```
Website (Next.js) ──┐
                    ├── /api/* ── D1 database (users, orders, devices, designs, audit log, page views)
Phone app (Flutter) ┘        (website uses a cookie, the app a Bearer token — same accounts)
      │
      └── Bluetooth LE ── Nannos (ESP32-S3): shows moods while you play
```

The 3D Nannos is one three.js model (`apps/web/src/lib/nannos-3d.ts`). The website uses it directly; the app shows it through `/embed/nannos` in a WebView (2D fallback offline).

## Day-to-day

### Website
```bash
cd apps/web
npm run dev            # local dev at http://localhost:3000 (uses a local D1)
npm run db:migrate:local
npm run deploy         # build + deploy to Cloudflare
```

### Admin account
1. Open `F:\Nannos\.admin.env` (git-ignored) and fill in `ADMIN_PASSWORD=`.
2. `cd apps/web && npm run seed:admin`
3. The script hashes the password into the live database and blanks it in the file. Sign in at `/signin`.

### App
```bash
cd apps/mobile
flutter run                      # on a USB/wireless-debug phone, with hot reload
flutter test                     # game engine tests
flutter build web --release && npx --prefix ../web wrangler deploy     # update the web preview
flutter build apk --release --split-per-abi                            # Android APK
```

### Firmware
```bash
cd firmware
pio run -t upload && pio device monitor
```

## Auto-deploy (GitHub Actions)

Every push to `main` runs `.github/workflows/deploy.yml`: app tests, signed Android APK
(served at `/download/nannos-android.apk`), D1 migrations, website + API, and the app web preview.

It needs four repository secrets (Settings → Secrets and variables → Actions):

| Secret | What it is |
|---|---|
| `CLOUDFLARE_API_TOKEN` | Cloudflare API token with **Workers Scripts: Edit** and **D1: Edit** |
| `CLOUDFLARE_ACCOUNT_ID` | Cloudflare account ID |
| `ANDROID_KEYSTORE_BASE64` | Release keystore, base64 (kept in the git-ignored `.secrets/` folder) |
| `ANDROID_KEYSTORE_PASSWORD` | Its password (also in `.secrets/`) |

Back up `.secrets/nannos-release.jks` and its password somewhere safe. Android only installs an update
over the existing app if it is signed with the same key; lose it and everyone must uninstall to update.

## Games in the app

Chess (own engine, levels rated about 500 / 1000 / 1500 / 2000), checkers, Reversi, Connect Four,
tic tac toe, Dots & Boxes, Memory Match, Rock Paper Scissors and Nannos Says. Each opens a lobby with
rules and a level picker; results are kept per level on the phone. Engines live in `apps/mobile/lib/games`
and are covered by `apps/mobile/test/engines_test.dart` (chess move generation is perft-verified).

## Licenses to know
- BLE in the app uses `universal_ble` (BSD-3). `flutter_blue_plus` was avoided: it needs a paid license for any commercial use.
- Chess piece art: `chess_vectors_flutter` (MIT). Chess rules in the UI: `chess` (BSD-2). The chess engine is our own code.
- Sound: `audioplayers` (MIT). All sound effects are synthesised in code, no audio files.
