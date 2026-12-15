#!/usr/bin/env bash
# Read-only healthcheck for a Peloton Bike+ over Wi-Fi ADB.
# Usage: ./scripts/peloton-healthcheck.sh <BIKE_IP[:5555]>

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <BIKE_IP[:5555]>" >&2
  exit 1
fi

TARGET="$1"
if [[ "$TARGET" != *:* ]]; then
  TARGET="${TARGET}:5555"
fi

echo "==> Connecting to ${TARGET}..."
adb connect "$TARGET" >/dev/null
adb -s "$TARGET" get-state >/dev/null

echo
echo "=== Device ==="
printf "Model: %s | Android: %s (SDK %s) | ABI: %s\n" \
  "$(adb -s "$TARGET" shell getprop ro.product.model | tr -d '\r')" \
  "$(adb -s "$TARGET" shell getprop ro.build.version.release | tr -d '\r')" \
  "$(adb -s "$TARGET" shell getprop ro.build.version.sdk | tr -d '\r')" \
  "$(adb -s "$TARGET" shell getprop ro.product.cpu.abilist | tr -d '\r')"

echo
echo "=== Default Home Launcher ==="
adb -s "$TARGET" shell cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME | tr -d '\r'

echo
echo "=== Sideloaded (installer=null) App Versions ==="
while read -r line; do
  pkg=$(echo "$line" | sed -E 's/^package:([^ ]+).*/\1/')
  ver=$(adb -s "$TARGET" shell dumpsys package "$pkg" </dev/null | grep -E 'versionCode=|versionName=' | tr -d '\r' | tr '\n' ' ')
  printf "  %-38s %s\n" "$pkg" "$ver"
done < <(adb -s "$TARGET" shell pm list packages -3 -i | tr -d '\r' | grep 'installer=null$' | sort)

echo
echo "=== Peloton SystemPluginUI (Netflix Overlay / Inactivity Guard) ==="
if adb -s "$TARGET" shell pm list packages -d | tr -d '\r' | grep -qx 'package:com.onepeloton.systempluginui'; then
  echo "  com.onepeloton.systempluginui: DISABLED (clean Netflix mode active)"
else
  echo "  com.onepeloton.systempluginui: ENABLED (will draw energy strip & 10m inactivity timeout on Netflix)"
fi

echo
echo "=== Grupetto Overlay Service ==="
if adb -s "$TARGET" shell dumpsys activity services com.spop.poverlay | grep -q 'isForeground=true'; then
  echo "  OverlayService: RUNNING (foreground)"
else
  echo "  OverlayService: NOT RUNNING"
fi

echo
echo "=== Bluetooth Bonded Devices (Checking for DUAL HeartCast Trap) ==="
BONDED=$(adb -s "$TARGET" shell dumpsys bluetooth_manager | awk '/Bonded devices:/{flag=1;next}/mSnoopLogSetting/{flag=0}flag' | tr -d '\r')
if [[ -z "$BONDED" ]]; then
  echo "  (none)"
else
  echo "$BONDED" | sed 's/^/  /'
  if echo "$BONDED" | grep -iqE 'heartcast.*DUAL|DUAL.*heartcast'; then
    echo
    echo "  [WARN] HeartCast is bonded as [ DUAL ]! Android 10 connectGatt(TRANSPORT_AUTO)"
    echo "         will fail with 5.12s BR/EDR page timeout (status=133). Forget HeartCast in"
    echo "         Android Bluetooth Settings and connect BLE-only inside Grupetto."
  fi
fi

echo
echo "=== Recent Heart Rate GATT Errors (if any) ==="
GPID=$(adb -s "$TARGET" shell pidof com.spop.poverlay | tr -d '\r' || true)
if [[ -n "$GPID" ]]; then
  ERRS=$(adb -s "$TARGET" logcat -d --pid="$GPID" | grep -E 'status=133|status=0.*00002a37|setCharacteristicNotification' | tail -n 5 || true)
  if [[ -n "$ERRS" ]]; then
    echo "$ERRS" | sed 's/^/  /'
  else
    echo "  (no recent GATT 133 errors or HR notifications in current log buffer)"
  fi
else
  echo "  (Grupetto process not running)"
fi
