#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026-2027 ASPTechnologies Incorporation
# SPDX-License-Identifier: MIT

# Build, install and run Purseleaf on Android, preferring a USB-connected
# phone over an emulator. Starts an emulator if nothing is connected.
# Extra arguments are passed to `flutter run`, e.g. scripts/run-android.sh --release
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
ADB="$ANDROID_HOME/platform-tools/adb"

"$ADB" start-server >/dev/null

# Serials of devices that are ready ("device" state)
mapfile -t ready < <("$ADB" devices | awk 'NR>1 && $2=="device" {print $1}')
serial=""
for s in "${ready[@]}"; do
    [[ $s != emulator-* ]] && { serial=$s; break; }
done
serial="${serial:-${ready[0]:-}}"

if [[ -z $serial ]]; then
    "$PROJECT_ROOT/scripts/start_emulator.sh"
    serial="emulator-5554"
fi

echo "Using device: $serial ($("$ADB" -s "$serial" shell getprop ro.product.model | tr -d '\r'))"
exec flutter run --device-id "$serial" "$@"
