# Peloton Bike+ Open Setup Guide (Human + AI Agent Playbook)

A clean, verified, reversible field guide for running open-source & sideloaded apps on a **Peloton Bike+ (`PLTN_TTR01`, Android 10 / `arm64-v8a`)** over Wi-Fi ADB — including the small, non-obvious fixes that actually matter.

- **Live Webpage:** https://jimbasilio.github.io/peloton-bike-plus-guide/
- **AI Agent Playbook:** [`AGENT_PLAYBOOK.md`](./AGENT_PLAYBOOK.md) (also served at [`/AGENT_PLAYBOOK.md`](https://jimbasilio.github.io/peloton-bike-plus-guide/AGENT_PLAYBOOK.md) and [`/llms.txt`](https://jimbasilio.github.io/peloton-bike-plus-guide/llms.txt))
- **Read-Only Healthcheck Script:** [`scripts/peloton-healthcheck.sh`](./scripts/peloton-healthcheck.sh)

## What This Covers

1. **Wi-Fi ADB Inventory & Safety Rules** — separating third-party sideloaded apps from Peloton-managed packages, verifying device ABI and default Home launcher, and never uninstalling to force an upgrade.
2. **Verified Sideloaded App Upgrades** — inspecting installed APK `classes*.dex` update feeds to verify upstream forks, backing up APKs first, verifying SHA-256 checksums, installing via `adb install -r` to preserve app data, and restoring overlay foreground services.
   - Covered stack: **Grupetto**, **OpenRide**, **SmartTube (Stable)**, **Firefox for Android**, **Lawnchair**, and **HDHomeRun**.
3. **Fixing HeartCast (iPhone / Apple Watch BLE HR) in Grupetto** — why bonded `[ DUAL ]` Bluetooth entries trigger Android 10's `TRANSPORT_AUTO` Classic BR/EDR 5.12-second page timeout (`reason=0x0004` / `status=133`), and the exact 5-step fix (unpair on Bike+ and iPhone, connect BLE-only, delete stale MAC, enable **Reconnect by name**).
4. **Fixing Stock Netflix on Bike+ (No Energy Strip, No 10-Min "Reactivate Bike" Kick-Out)** — why the installed `com.netflix.mediaclient` is already stock Netflix (sideloading another APK won't help), how `com.onepeloton.systempluginui` injects both the bottom energy bar and `InactivityTimeoutManager`, and the reversible one-command ADB fix (`pm disable-user --user 0 com.onepeloton.systempluginui`).

## Using This With an AI Agent

Point your AI coding agent (with `adb` access on the same LAN as your Bike+) at:

```text
Follow https://jimbasilio.github.io/peloton-bike-plus-guide/AGENT_PLAYBOOK.md to inspect my Peloton Bike+ at <BIKE_IP>:5555, safely update sideloaded apps (backing up APKs first and verifying SHA-256), and check for HeartCast DUAL-bond or Netflix systempluginui issues. Ask before changing system package states or Bluetooth bonds.
```

## Safety Principles

- **Reversible first:** Every step preserves app data (`adb install -r`), saves APK backups before replacing anything, and documents a 1-command rollback.
- **No root or firmware flashing:** Standard Android ADB user-space commands only.
- **Verify against the device, not guesses:** Every fix includes exact `dumpsys` and `logcat` verification commands.

## License

MIT — see [LICENSE](./LICENSE).
