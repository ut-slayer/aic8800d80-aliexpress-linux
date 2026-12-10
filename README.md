# KEBIDUMEI AX900 (AIC8800D80) USB WiFi 6 + Bluetooth 5.4 dongle on Linux

*[Versión en español](LEEME.md)*

This is for the **KEBIDUMEI AX900** USB dongle sold on AliExpress as "WiFi 6 + Bluetooth 5.4,
AX900, Driver Free" (item [1005013059753530](https://www.aliexpress.com/item/1005013059753530.html),
variant "900Mbps and BT5.4"). It is a small black stick with a green "WiFi 6 / Driver Free" logo
and "BT+AX900 USB Adapter" printed on it.

<img src="images/kebidumei-ax900.jpg" alt="KEBIDUMEI AX900 USB dongle" width="300">

**The listing says the chip is a Realtek RTL8851BU, but the one received was an AICSemi
AIC8800D80**, which needs a completely different driver. The listing's own setup pictures
give it away: the Windows installer they show is `aic8800d80 windows wifi driver install.exe`.

<img src="images/listing-step2-aic8800d80-installer.jpg" alt="Setup step from the listing showing the aic8800d80 installer" width="500">

 Dual band (2.4 and 5 GHz), WiFi 6, plus
Bluetooth. Linux has no driver for it out of the box. This repository gets it working with
[Radxa's aic8800 driver](https://github.com/radxa-pkg/aic8800) and a udev rule.

Other dongles with the same chip are likely to work too: check the USB IDs below. The listing's
150 Mbps variants were not tested and probably use a different chip.

Tested on Ubuntu 26.04 (kernel 7.0) and Ubuntu 26.10 (kernel 7.3), x86_64.

## Is this my dongle?

Plug it in and run `lsusb`. It changes its USB ID three times:

| Stage | USB ID | What it is | What moves it to the next stage |
|---|---|---|---|
| 1 | `a69c:5721` | Fake CD-ROM with the Windows installer | the udev rule (`usb_modeswitch -K`) |
| 2 | `a69c:8d80` | Chip waiting for its firmware | the `aic_load_fw` module |
| 3 | `368b:8d81` | WiFi + Bluetooth ready | `aic8800_fdrv` (WiFi), `btusb` (Bluetooth) |

If yours shows `a69c:5721` before installing anything, this is for you. If it shows a
Realtek ID (`0bda:…`) instead, you got an RTL8851BU and need a different driver.
If it gets stuck at stage 1 or 2, there is no WiFi interface.

## Install

```bash
git clone https://github.com/ut-slayer/aic8800d80-aliexpress-linux.git
cd aic8800d80-aliexpress-linux
./install.sh
```

Then unplug the dongle and plug it back in. A new `wlx…` interface shows up in NetworkManager.

`install.sh` downloads Radxa's driver release `5.0+git20260123.5f7be68d-11` (the one tested here),
checks its SHA-256, installs it with DKMS (it rebuilds itself for every new kernel) and copies the
udev rule to `/etc/udev/rules.d/`.

**No other network?** On another computer, download these two files from
[Radxa's release page](https://github.com/radxa-pkg/aic8800/releases/tag/5.0%2Bgit20260123.5f7be68d-11),
put them in a folder together with this repository and run `./install.sh that-folder`:

- `aic8800-firmware_5.0+git20260123.5f7be68d-11_all.deb`
- `aic8800-usb-dkms_5.0+git20260123.5f7be68d-11_all.deb`

You will also need `usb-modeswitch`, `dkms` and the kernel headers, which most desktop
installs already have.

## What the udev rule does

[`70-aic8800d80-aliexpress.rules`](70-aic8800d80-aliexpress.rules) does three things:

1. **Ejects the fake CD** (`a69c:5721`) so the dongle switches to WiFi mode. The
   `usb-modeswitch` database does not know this device.
2. **Teaches the driver the ID `368b:8d81`**, which Radxa's current release does not list.
   This was added upstream in [radxa-pkg/aic8800#118](https://github.com/radxa-pkg/aic8800/pull/118)
   (merged December 2026); once a release includes it, this part is no longer needed.
3. **Hides the Bluetooth interfaces**, see below.

## Bluetooth

The dongle has Bluetooth, but **it only works with the firmware Windows loads**.
This chip revision is `chip_id=7, chip_mcu_id=1`:

- **With Radxa's firmware, Bluetooth does not answer** (`HCI reset -110` in `dmesg`), so the
  udev rule hides it.
- **With the firmware Windows loads, it works** with the standard `btusb` driver. If you dual
  boot and restart from Windows to Linux without unplugging the dongle or powering off, it keeps
  that firmware, and you can turn Bluetooth on with:

  ```bash
  ./enable-bluetooth.sh
  ```

  WiFi keeps working. After unplugging it or a full power off, Bluetooth stops working again
  until you go through Windows.

On Windows it needs no driver: Microsoft's generic Bluetooth driver handles it.

**Possible permanent fix (not tested here):** the `legacy-mcu1` branch of
[shenmintao/aic8800d80](https://github.com/shenmintao/aic8800d80/tree/legacy-mcu1) targets this
chip revision. To try it, remove Radxa's driver and rule 3 first.

**Bluetooth devices and dual boot:** since Windows and Linux share the same dongle, a device paired
in one system may connect in the other but not send any input. Forget it and pair it again.

## Troubleshooting

1. `lsusb | grep -iE 'a69c|368b'`: which stage is it in (table above)?
2. `dkms status | grep aic`: it must say `installed` for your kernel (`uname -r`).
   If not, run `sudo dkms autoinstall` and read `/var/lib/dkms/aic8800-usb/*/build/make.log`.
3. `journalctl -k -b | grep -iE 'aic|8d81'`: driver errors.
4. Unplugging it and plugging it back in usually helps.

The `trace_printk` / "DEBUG kernel" warning in `dmesg` comes from the driver and is harmless.

## Performance

On a 5 GHz network, channel 36, 80 MHz, WiFi 6: 324–432 Mbps link rate down and 216–360 Mbps up,
at −54 to −59 dBm. Real downloads were limited by the internet connection, not by the dongle.

## Credits

The driver and firmware are [Radxa's packaging](https://github.com/radxa-pkg/aic8800) of AICSemi's
code. The driver source is GPL-2.0 and Radxa's packaging is GPL-3.0-or-later. This repository only adds the udev rule, the scripts and the notes. The two pictures come from
the seller's AliExpress listing and are shown only to identify the product.

Everything else in this repository is under the [MIT License](LICENSE).
