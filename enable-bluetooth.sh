#!/bin/bash
# Turns on the Bluetooth of the AIC8800D80 dongle (368b:8d81) without touching WiFi.
# Only works while the dongle still runs the firmware Windows loaded into it, i.e. after a
# warm reboot from Windows without unplugging it or powering the PC fully off. See README.md.

dev=""
for d in /sys/bus/usb/devices/*; do
    [ -f "$d/idVendor" ] || continue
    if [ "$(cat "$d/idVendor")" = "368b" ] && [ "$(cat "$d/idProduct")" = "8d81" ]; then
        dev=$(basename "$d"); break
    fi
done
[ -n "$dev" ] || { echo "Dongle not found in 368b:8d81 mode (check lsusb)."; exit 1; }

for i in 0 1; do
    intf=/sys/bus/usb/devices/$dev:1.$i
    [ -e "$intf" ] || continue
    sudo sh -c "echo 1 > $intf/authorized"
    sleep 1
    [ -e "$intf/driver" ] || sudo sh -c "echo $dev:1.$i > /sys/bus/usb/drivers/btusb/bind" 2>/dev/null
done

sleep 4
if ls /sys/class/bluetooth 2>/dev/null | grep -q hci; then
    echo "Bluetooth is on:"
    timeout 5 bluetoothctl show | grep -E 'Controller|Powered'
else
    echo "Bluetooth did not come up. The dongle probably runs Radxa's firmware (it was unplugged"
    echo "or the PC was powered off). Check: journalctl -k --since '-1min' | grep -i bluetooth"
fi
