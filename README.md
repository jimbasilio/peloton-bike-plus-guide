# Peloton Bike+ Open Setup Guide

> [!NOTE]
> **Start with [Bike Studio](https://github.com/jimbasilio/bike-studio) instead if you're setting up a bike today.**
> This started as my personal notes after letting my Peloton subscription expire, and it eventually turned into Bike Studio: a dedicated home screen for Peloton tablets with built-in app updates (OpenRide, Grupetto, AfferFree, Bike Studio) and a much simpler setup.
>
> I'm leaving this repo up mainly for a few specific troubleshooting notes that people still link to (like turning on Wi-Fi ADB over USB-C and fixing HeartCast / Apple Watch heart rate in Grupetto).

Notes from setting up my Peloton Bike+ to run third-party riding and streaming apps without rooting it or doing anything permanent.

- **Web version:** https://jimbasilio.github.io/peloton-bike-plus-guide/
- **Step-by-step / AI agent commands:** [`AGENT_PLAYBOOK.md`](./AGENT_PLAYBOOK.md) (also at [`/AGENT_PLAYBOOK.md`](https://jimbasilio.github.io/peloton-bike-plus-guide/AGENT_PLAYBOOK.md) and [`/llms.txt`](https://jimbasilio.github.io/peloton-bike-plus-guide/llms.txt))
- **Quick read-only check script:** [`scripts/peloton-healthcheck.sh`](./scripts/peloton-healthcheck.sh)

## What's in here

- **Turning on Wi-Fi ADB (USB-C required first):** The Bike+ doesn't have wireless ADB out of the box, so you have to plug a laptop into the back of the tablet with a USB-C data cable once to turn it on.
- **Fixing HeartCast (iPhone / Apple Watch HR) in Grupetto:** If Grupetto sees HeartCast but never shows a heart rate, Android probably paired the iPhone as a regular Bluetooth device instead of BLE-only. The playbook has the 5-step fix (unpair on both the bike and iPhone, connect straight inside Grupetto, and turn on **Reconnect by name**).
- **Stopping Peloton from interrupting Netflix:** The Netflix app already on the Bike+ is normal Netflix, so sideloading another copy doesn't help. Peloton's system plugin (`com.onepeloton.systempluginui`) is what draws the bottom energy bar and boots you out after 10 minutes of not pedaling. One reversible ADB command shuts that off.
- **Updating sideloaded apps without losing data:** Older notes on backing up APKs and updating apps like Grupetto, OpenRide, SmartTube, Firefox, and HDHomeRun with `adb install -r` so your ride history and logins stay intact. (Bike Studio handles updates for the core riding apps on-screen now.)
- **Handing it off to an AI agent:** Once ADB is connected, you can point a local coding agent at `AGENT_PLAYBOOK.md` to run the checks or fixes for you.

## Ground rules

- **No rooting, no flashing:** Everything here uses normal Android ADB commands.
- **Reversible:** Nothing gets wiped or uninstalled to force an update, and every change has a one-line way to undo it.

## License

MIT (see [LICENSE](./LICENSE)).
