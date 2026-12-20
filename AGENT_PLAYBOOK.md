# Peloton Bike+ AI Agent Playbook

> **Newer setup available:** For full Peloton Bike / Bike+ setup, a dedicated landscape home screen, in-app updates, and `bikestudio-ctl` automation, see **[Bike Studio](https://github.com/jimbasilio/bike-studio)** and its [`AGENTS.md`](https://github.com/jimbasilio/bike-studio/blob/main/AGENTS.md). Keep using this playbook as a reference for wired-to-Wi-Fi ADB setup, `classes*.dex` APK checks, HeartCast BLE HR (`status=133`) troubleshooting, and Netflix `com.onepeloton.systempluginui` diagnostics.
>
> **Audience:** AI coding agents (and humans) managing a Peloton Bike+ (`PLTN_TTR01`, Android 10 / API 29, `arm64-v8a`) over ADB.
> **Safety contract:** Never flash firmware, never root, never run `adb uninstall` to force an incompatible APK install (an APK backup is **not** an app-data backup), and always report **version**, **launch**, **service**, and **ride/telemetry** checks separately.

---

## 0. Initial Wired USB-C Setup (Required First)

A Peloton Bike+ does **not** expose wireless ADB out of the box. The user **must** first connect a computer directly to the back of the Bike+ tablet using a **USB-C data cable** (a charge-only cable will not work):

1. On the Bike+, open **Android Settings > About tablet** and tap **Build number** 7 times until Developer Options unlock.
2. Open **System > Developer options** and enable **USB debugging**.
3. Plug in over USB-C and verify the device appears:
   ```bash
   adb devices -l
   ```
   Have the user accept the **"Allow USB debugging?"** prompt on the Bike+ screen (check *Always allow from this computer*).
4. Read the Bike+'s Wi-Fi IP and enable TCP ADB on port `5555`:
   ```bash
   adb shell ip -f inet addr show wlan0 | grep inet
   adb tcpip 5555
   ```
5. Unplug USB-C and verify wireless ADB:
   ```bash
   export BIKE="<BIKE_IP>:5555"
   adb connect "$BIKE"
   adb devices -l
   ```
   Note: If the Bike+ fully reboots, Android resets `adbd` back to USB-only, so USB-C + `adb tcpip 5555` must be run briefly again. Assigning a static DHCP reservation on the home router keeps `<BIKE_IP>` stable.

---

## 1. Pre-Flight & Wi-Fi ADB Inventory

Set the target variable (replace `<BIKE_IP>` with the Bike+'s LAN IPv4 address):

```bash
export BIKE="<BIKE_IP>:5555"
adb connect "$BIKE"
adb devices -l
```

Expected device line includes `model:PLTN_TTR01` and `device:TTR01` (or the user's Peloton tablet model).

Run a read-only baseline check:

```bash
# OS, SDK, ABI
adb -s "$BIKE" shell getprop ro.build.version.release
adb -s "$BIKE" shell getprop ro.build.version.sdk
adb -s "$BIKE" shell getprop ro.product.cpu.abilist

# Third-party packages + installer channel
adb -s "$BIKE" shell pm list packages -3 -i

# Default Home launcher
adb -s "$BIKE" shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME

# Currently active app and Grupetto overlay service
adb -s "$BIKE" shell dumpsys activity activities | grep -E 'mResumedActivity|topResumedActivity' | head -n 5
adb -s "$BIKE" shell dumpsys activity services com.spop.poverlay | head -n 30

# Disabled system packages
adb -s "$BIKE" shell pm list packages -d
```

**Active-use guard:** Before updating any app, check whether the user is mid-ride or actively watching media (`mResumedActivity` and live telemetry). Do not interrupt an active workout without confirming first.

---

## 2. Safely Upgrading Sideloaded Apps

### Rule 1: Separate Sideloaded vs. Peloton-Managed Packages
In `pm list packages -3 -i`:
- Packages with `installer=com.onepeloton.dm.android` or `installer=com.peloton` are Peloton-managed (e.g., `com.onepeloton.*`, stock `com.netflix.mediaclient`). Leave their update channel alone.
- Packages with `installer=null` are sideloaded. Inspect each installed version:

```bash
for pkg in com.spop.poverlay dev.digitalducktape.openride.real org.smarttube.stable org.mozilla.firefox app.lawnchair com.silicondust.view; do
  if adb -s "$BIKE" shell pm path "$pkg" >/dev/null 2>&1; then
    echo "--- $pkg ---"
    adb -s "$BIKE" shell dumpsys package "$pkg" | grep -E 'versionCode=|versionName=|lastUpdateTime='
  fi
done
```

### Rule 2: Verify Upstream Fork & Update Feed from the Installed APK
Never assume an upstream repo from the app name alone (many Bike+ apps have forks or beta channels with different signing keys). Pull the installed APK and inspect embedded URLs in `classes*.dex`:

```bash
mkdir -p ./peloton-backups/inspect
APK_PATH=$(adb -s "$BIKE" shell pm path <package> | tr -d '\r' | sed 's/^package://')
adb -s "$BIKE" pull "$APK_PATH" ./peloton-backups/inspect/<package>.apk
unzip -p ./peloton-backups/inspect/<package>.apk 'classes*.dex' | strings | grep -Ei 'github\.com/|api\.github' | sort -u | head -n 20
```

Keep the installed release channel unless the user explicitly asks to switch (e.g., stay on Lawnchair stable/beta rather than jumping to nightly; keep `openride.real` on `openride-real-*.apk` and do not confuse it with `openride.beta`).

### Known Official Primary Sources (`arm64-v8a`)

| App | Package ID | Official Source / Release Feed | Notes |
| --- | --- | --- | --- |
| **Grupetto** | `com.spop.poverlay` | `https://api.github.com/repos/doudar/grupetto/releases` | Verify `grupetto-v*.apk` SHA-256 digest from GitHub Releases API. `v0.0.65+` also adds in-app updates under *About & updates*. |
| **OpenRide** | `dev.digitalducktape.openride.real` | `https://api.github.com/repos/digitalducktape/OpenRide/releases` | Match `openride-real-*.apk` for `.real`. Do not overwrite `.beta` with `.real`. |
| **SmartTube (Stable)** | `org.smarttube.stable` | `https://api.github.com/repos/yuliskov/SmartTube/releases` | Look for non-prerelease tags ending in `s` and asset `SmartTube_stable_*_arm64-v8a.apk`. |
| **Firefox** | `org.mozilla.firefox` | `https://product-details.mozilla.org/1.0/mobile_versions.json` -> `https://archive.mozilla.org/pub/fenix/releases/<ver>/android/fenix-<ver>-android-arm64-v8a/fenix-<ver>.multi.android-arm64-v8a.apk` | Match `arm64-v8a`. Android enforces Mozilla's APK signature on `install -r`. |
| **Lawnchair** | `app.lawnchair` | `https://api.github.com/repos/LawnchairLauncher/lawnchair/releases` | Ignore `nightly` unless the user is already on nightly. |
| **HDHomeRun** | `com.silicondust.view` | `https://download.silicondust.com/hdhomerun/hdhomerun_view_android.apk` | Check `Location:` header via `curl -sSI` to see the dated filename before downloading. |

### Rule 3: Backup, Checksum Verify, and `adb install -r`

```bash
DATE=$(date +%Y%m%d)
BACKUP_DIR="./peloton-backups/$DATE"
mkdir -p "$BACKUP_DIR/backup" "$BACKUP_DIR/new"

# 1. Back up every APK you plan to upgrade
for pkg in <packages_to_upgrade>; do
  mkdir -p "$BACKUP_DIR/backup/$pkg"
  for p in $(adb -s "$BIKE" shell pm path "$pkg" | tr -d '\r' | sed 's/^package://'); do
    adb -s "$BIKE" pull "$p" "$BACKUP_DIR/backup/$pkg/"
  done
done

# 2. Download verified publisher assets into "$BACKUP_DIR/new"
# 3. Verify published SHA-256 digests (GitHub API asset.digest field)
sha256sum -c checksums.txt

# 4. Install with -r ONLY (preserves app data & enforces signature match)
adb -s "$BIKE" install -r "$BACKUP_DIR/new/<asset>.apk"
```

**If `adb install -r` fails** (e.g., `INSTALL_FAILED_UPDATE_INCOMPATIBLE`): **STOP.** Do **not** run `adb uninstall` to force it. You downloaded the wrong fork, channel, or signing key.

### Rule 4: Post-Upgrade Verification & Overlay Restoration

1. Read back versions from `dumpsys package <pkg>` before claiming success.
2. Re-check default Home:
   ```bash
   adb -s "$BIKE" shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME
   ```
3. If `com.spop.poverlay/.overlay.OverlayService` was running before the upgrade, relaunch Grupetto (`am start -n com.spop.poverlay/.MainActivity`), restore the overlay via its own **Start overlay** control, and confirm the foreground service is live:
   ```bash
   adb -s "$BIKE" shell dumpsys activity services com.spop.poverlay | grep -E 'ServiceRecord|isForeground='
   ```

---

## 3. Fixing HeartCast (iPhone / Apple Watch BLE HR) Not Connecting to Grupetto

### Symptom & Root Cause
Grupetto scans and immediately sees HeartCast, tries to connect, and loops forever showing no BPM.

**Verify via ADB diagnostics:**

```bash
# Check Bluetooth bonded devices for [ DUAL ] HeartCast
adb -s "$BIKE" shell dumpsys bluetooth_manager | grep -A 12 'Bonded devices'

# Check Grupetto + GATT logs for 5.12s status=133 / reason=0x0004 loop
GPID=$(adb -s "$BIKE" shell pidof com.spop.poverlay | tr -d '\r')
adb -s "$BIKE" logcat -d --pid="$GPID" | grep -iE 'BluetoothGatt|HeartRate|status=' | tail -n 30
adb -s "$BIKE" logcat -d | grep -iE 'btif_get_device_type|reason=0x0004|GATT_ERROR\(133\)|HeartCast|connectAutoConnectDevice' | tail -n 30
```

**Why it fails:**
1. When HeartCast on an iPhone is paired/bonded in Android Bluetooth Settings (or via Peloton's HRM picker), Android stores it as a **`[ DUAL ]` (`type 3`, Classic BR/EDR + BLE)** device.
2. Grupetto's `HeartRateBluetoothAccess.kt` connects with the 3-argument `device.connectGatt(context, false, callback)`, which defaults to `TRANSPORT_AUTO` instead of `BluetoothDevice.TRANSPORT_LE`.
3. On Android 10's BlueDroid stack, `TRANSPORT_AUTO` against a bonded `DUAL` device initiates a **Classic Bluetooth (BR/EDR) page**. Because HeartCast only advertises BLE Heart Rate Service (`0x180D`), the BR/EDR page times out after **5.12 seconds** (`0x2000` slots) with **`reason=0x0004` (`HCI_ERR_PAGE_TIMEOUT`)**, and Android returns **`status=133` (`GATT_ERROR`)** in an endless retry loop.
4. Additionally, Peloton's background `com.onepeloton.workoutservices.app` repeatedly scans and tries `connectAutoConnectDevice` against that bonded entry.

### Exact Fix (Reversible, Zero Root)

1. **Forget/unpair HeartCast in Bike+ Android Bluetooth Settings** (leave Bluetooth headphones/AirPods bonded):
   ```bash
   adb -s "$BIKE" shell am start --activity-clear-task -a android.settings.BLUETOOTH_SETTINGS
   ```
   Use `uiautomator dump` (or ask the user to tap) the **Settings gear** next to `HeartCast-iPhon` > **FORGET** > **FORGET DEVICE**.
   Verify it is removed from `dumpsys bluetooth_manager | grep -A 10 'Bonded devices'`.
2. **Forget the Bike+ / Peloton on the iPhone** (*iPhone Settings > Bluetooth > Forget This Device*) so iOS does not re-bond Classic Bluetooth later.
3. **Connect directly in Grupetto (BLE-only, no OS pairing required):**
   - Open Grupetto (`am start -n com.spop.poverlay/.MainActivity`) > **Sensors > Pair a heart-rate monitor**.
   - Under **Discover**, HeartCast now appears with its unbonded BLE address (`type 2`, LE-only). Tap **Connect**.
4. **Remove the stale bonded MAC** from Grupetto's **Saved devices** list (swipe the saved-devices list if needed and tap **Forget** on the old `Not Connected` entry).
5. **Enable "Reconnect by name":**
   - Scroll to the bottom of Grupetto's **Heart rate** dialog and toggle **Reconnect by name** ON (`checked="true"`). Because an unbonded iPhone rotates its BLE Resolvable Private Address, name-matching ensures Grupetto auto-reconnects on future rides.

### Verification
Confirm in `logcat` that Grupetto connects in ~100-200 ms with `status=0` and enables Heart Rate Measurement notifications (`00002a37-0000-1000-8000-00805f9b34fb`):

```bash
GPID=$(adb -s "$BIKE" shell pidof com.spop.poverlay | tr -d '\r')
adb -s "$BIKE" logcat -d --pid="$GPID" | grep -iE 'onClientConnectionState|onSearchComplete|00002a37' | tail -n 15
```

Expected: `status=0`, `setCharacteristicNotification() - uuid: 00002a37-0000-1000-8000-00805f9b34fb enable: true`, and live BPM shown in Grupetto.

---

## 4. Fixing Stock Netflix (Removing Peloton's Bottom Energy Strip & 10-Min Kick-Out)

### Root Cause (Do Not Sideload Another Netflix APK)
Verify the installed Netflix package first:

```bash
adb -s "$BIKE" shell dumpsys package com.netflix.mediaclient | grep -E 'versionName=|installerPackageName=|signatures'
```

- `com.netflix.mediaclient` on the Bike+ is **unmodified, official Netflix** (signed by Netflix's release key).
- Sideloading a different mobile Netflix APK keeps the same package ID `com.netflix.mediaclient` and triggers the exact same Peloton behavior.
- Watching Netflix in Firefox Android (Desktop mode) is blocked by Netflix's mobile browser checks; Android TV Netflix (`com.netflix.ninja`) fails Netflix TV certification checks on non-TV hardware.
- **Actual culprit:** `com.onepeloton.systempluginui` (a SystemUI plugin loaded into `com.android.systemui` via `com.android.systemui.permission.PLUGIN`). When it detects `com.netflix.mediaclient` in the foreground, it:
  1. Renders Peloton's own bottom energy/metrics strip over Netflix (`PelotonOverlayPlugin` / `SystemPluginMetricsService`).
  2. Starts `InactivityTimeoutManager` (`Starting entertainment inactivity timeout of 10m`) whenever no Peloton subscription workout is active. When the timer expires, it logs `Entertainment inactivity timeout hit; booting to profile picker`, force-stops `com.netflix.mediaclient`, and launches `com.peloton.activity` (reactivation screen).

### Reversible 1-Command Fix

> Ask the user for confirmation before changing system package states.

```bash
adb -s "$BIKE" shell pm disable-user --user 0 com.onepeloton.systempluginui
```

### Verification

```bash
# 1. Confirm disabled state
adb -s "$BIKE" shell pm list packages -d

# 2. Confirm core SystemUI and Grupetto remain healthy
adb -s "$BIKE" shell ps -A | grep -E 'com\.android\.systemui|com\.spop\.poverlay'

# 3. Launch Netflix and verify zero Peloton overlay / inactivity logs
adb -s "$BIKE" shell monkey -p com.netflix.mediaclient -c android.intent.category.LAUNCHER 1
sleep 4
adb -s "$BIKE" logcat -d -t 200 | grep -iE 'InactivityTimeout|PelotonOverlayPlugin|Force stopping.*netflix' || echo "Clean: no Peloton interception"
```

### Rollback & OTA Note
- **Instant rollback:**
  ```bash
  adb -s "$BIKE" shell pm enable --user 0 com.onepeloton.systempluginui
  ```
- **Tradeoff:** Disables Peloton-native status-bar/keyguard overlay widgets (does not affect Android core SystemUI, Android Settings, Grupetto, OpenRide, SmartTube, Plex, Firefox, or custom launchers). A future Peloton OTA update may re-enable `com.onepeloton.systempluginui`; re-run the `disable-user` command if the energy strip reappears.

---

## 5. Customizing With an AI Agent (Once Wireless ADB Is Live)

Once Step 0 (USB-C -> `adb tcpip 5555`) is done, an AI agent on the same LAN can either duplicate this exact setup or help the user customize their own bike:
- Install or update the user's chosen launcher (e.g., Lawnchair) or build a bespoke Android launcher APK with their preferred layout, animation, and app shortcuts, then set it as the default `HOME` activity.
- Install and maintain the user's chosen workout stack (Grupetto, OpenRide, Switchback, or any other compatible APK) with automatic APK backups and SHA-256 verification.
- Install streaming apps for easy cardio days (SmartTube, Plex, Firefox, HDHomeRun) and keep stock Netflix clean via `com.onepeloton.systempluginui`.
- Run `./scripts/peloton-healthcheck.sh <BIKE_IP>:5555` anytime to verify device health before or after changes.
