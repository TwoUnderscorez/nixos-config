#!/usr/bin/env bash
# Disable ACPI wakeup sources that wake the PC right after sleep/hibernate.
# Writing a device name to /proc/acpi/wakeup *toggles* it, so only touch the
# ones that are currently enabled; this keeps the script safe to re-run.

# Add entries from: grep enabled /proc/acpi/wakeup
devices=(GP17 XHC0 XHC1 XHC2 GPP0 GPP7 UP00 DP00 DP30 EP00 DP38 DP40 DP60 XH00 DP68 GPP8 U4UP U4P0 U4P1 U4P2 UXHC U4P3 UHI0)

for device in "${devices[@]}"; do
  if grep -qw "^${device}.*enabled" /proc/acpi/wakeup; then
    echo "$device" >/proc/acpi/wakeup
    echo "Disabled $device"
  fi
done
