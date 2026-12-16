# Nannos BLE protocol v1

The app talks to Nannos over Bluetooth LE. The game logic always runs in the app; Nannos only shows reactions. Without a device, the app's on-screen buddy shows the same reactions.

| Item | Value |
|---|---|
| Advertised name | `Nannos-XXXX` (last 4 chars of the serial) |
| Service | `4e4e0001-7a6b-4c3e-9a2b-6e616e6e6f73` |
| RX (app → Nannos), write / write-without-response | `4e4e0002-7a6b-4c3e-9a2b-6e616e6e6f73` |
| TX (Nannos → app), notify | `4e4e0003-7a6b-4c3e-9a2b-6e616e6e6f73` |
| MTU | 185 requested; keep messages under 180 bytes |
| Encoding | One UTF-8 JSON object per write or notification; `t` = message type |

Source of truth in code:
- App: `apps/mobile/lib/services/protocol.dart`, `device_hub.dart`
- Firmware: `firmware/src/ble_link.*`, `firmware/src/main.cpp`

## Expressions

`idle, happy, sad, surprised, thinking, smug, angry, sleepy, love, wink, lookDown`

The same names are used by the website (`nannos-face.ts`), the app (`Expression` enum) and the firmware (`Expr`).

## App → Nannos

| `t` | Fields | Meaning |
|---|---|---|
| `hello` | `v` protocol version, `app` | Sent right after connecting. Nannos replies with `hello` and shows the pairing code for 15 s. |
| `expr` | `v` expression, `ms` optional hold time | Show a mood. After `ms` it returns to idle (or focus during Pomodoro). |
| `look` | `x`, `y` in −1..1 | Point the eyes. |
| `game` | `g` game id (`chess`, `checkers`, `tictactoe`, `connect4`), `e` moment | Informational. The app also sends the matching `expr`. Moments: `start, playerTurn, nannosThinking, nannosMoved, playerGreatMove, playerBlunder, playerCaptured, nannosCaptured, check, nannosWins, playerWins, draw`. |
| `pomo` | `s` = `start`/`resume`/`pause`/`stop`/`break`, `sec` | Pomodoro control. Nannos keeps its own countdown, so it finishes even if the phone leaves. |
| `set` | `k` = `brightness`/`volume` (0–100), `night` (bool), `personality` (`calm`/`cheeky`/`chatty`) | Settings, saved on the device. |
| `cfg` | `eyes`, `eyeColor`, `name` | Looks (ids from the customizer catalog). |
| `ping` | — | Nannos replies `pong`. |

## Nannos → App

| `t` | Fields | Meaning |
|---|---|---|
| `hello` | `serial` (`NNS-XXXXXX`), `fw`, `bat`, `code` (4 digits), `name` | Identity. The app asks the user to confirm `code`, then links `serial` to the account (`POST /api/devices`). |
| `touch` | `g` = `tap`/`pet`/`long` | Face touch gestures. |
| `shake` | — | Shake detected. |
| `bat` | `v` percent, `chg` bool | Battery update. |
| `pomo` | `s` = `done` | Focus session finished on the device. |
| `pong` | — | Reply to `ping`. |

## Example: a chess turn

```
app → {"t":"game","g":"chess","e":"nannosThinking"}
app → {"t":"expr","v":"thinking"}
      … app engine picks a move …
app → {"t":"game","g":"chess","e":"nannosCaptured"}
app → {"t":"expr","v":"smug","ms":1400}
app → {"t":"expr","v":"lookDown"}          // watching the player think
```
