# Peloton Bike+ Open Setup Guide (Human + AI Agent Playbook)

> [!NOTE]
> **Looking for the current setup and home screen?** This field guide has largely evolved into **[Bike Studio](https://github.com/jimbasilio/bike-studio)**, a purpose-built landscape home screen for Peloton Bike and Bike+ tablets with built-in GitHub Release updates (OpenRide, Grupetto, AfferFree, Bike Studio), a reversible setup helper (`bikestudio-ctl`), and an updated AI agent playbook (`AGENTS.md`).
>
> This repo stays online as a reference for **wired USB-C to Wi-Fi ADB setup**, **HeartCast BLE HR (`status=133`) troubleshooting**, and **`com.onepeloton.systempluginui` / Netflix forensics**.

A clean, verified, reversible field guide for running open-source and sideloaded apps on a **Peloton Bike+ (`PLTN_TTR01`, Android 10 / `arm64-v8a`)** over ADB, including the small setup steps that actually matter.

- **Live Webpage:** https://jimbasilio.github.io/peloton-bike-plus-guide/
- **AI Agent Playbook:** [`AGENT_PLAYBOOK.md`](./AGENT_PLAYBOOK.md) (also served at [`/AGENT_PLAYBOOK.md`](https://jimbasilio.github.io/peloton-bike-plus-guide/AGENT_PLAYBOOK.md) and [`/llms.txt`](https://jimbasilio.github.io/peloton-bike-plus-guide/llms.txt))
- **Read-Only Healthcheck Script:** [`scripts/peloton-healthcheck.sh`](./scripts/peloton-healthcheck.sh)

## What This Covers

0. **Initial Wired USB-C Setup (Required First)** - there is no wireless ADB out of the box; plug in with a USB-C data cable to unlock Developer Options, authorize ADB, and switch to Wi-Fi ADB (`adb tcpip 5555`).
1. **Wi-Fi ADB Inventory & Safety Rules** - separating third-party sideloaded apps from Peloton-managed packages, verifying device ABI and default Home launcher, and never uninstalling to force an upgrade.
2. **Verified Sideloaded App Upgrades** - inspecting installed APK `classes*.dex` update feeds to verify upstream forks, backing up APKs first, verifying SHA-256 checksums, installing via `adb install -r` to preserve app data, and restoring overlay foreground services.
   - Covered stack: **Grupetto**, **OpenRide**, **Switchback**, **SmartTube (Stable)**, **Firefox for Android**, **Lawnchair**, and **HDHomeRun**.
3. **Fixing HeartCast (iPhone / Apple Watch BLE HR) in Grupetto** - why bonded `[ DUAL ]` Bluetooth entries trigger Android 10's `TRANSPORT_AUTO` Classic BR/EDR 5.12-second page timeout (`reason=0x0004` / `status=133`), and the exact 5-step fix (unpair on Bike+ and iPhone, connect BLE-only, delete stale MAC, enable **Reconnect by name**).
4. **Fixing Stock Netflix on Bike+ (No Energy Strip, No 10-Min Kick-Out)** - why the installed `com.netflix.mediaclient` is already stock Netflix (sideloading another APK will not help), how `com.onepeloton.systempluginui` injects both the bottom energy bar and `InactivityTimeoutManager`, and the reversible one-command ADB fix (`pm disable-user --user 0 com.onepeloton.systempluginui`).
5. **Hooking Up Your AI Agent** - once wireless ADB is enabled over USB-C, point your AI coding agent at `AGENT_PLAYBOOK.md` to either duplicate this setup or build your own custom home screen, app stack, and ride workflow.

## Safety Principles

- **Reversible first:** Every step preserves app data (`adb install -r`), saves APK backups before replacing anything, and documents a 1-command rollback.
- **No root or firmware flashing:** Standard Android ADB user-space commands only.
- **Verify against the device, not guesses:** Every fix includes exact `dumpsys` and `logcat` verification commands.

## License

MIT (see [LICENSE](./LICENSE)).
