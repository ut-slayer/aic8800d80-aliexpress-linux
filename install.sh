#!/bin/bash
# Installs Radxa's aic8800 USB driver (the version tested with this dongle) and the udev rule.
# Usage: ./install.sh            downloads the two .deb files from Radxa's GitHub releases
#        ./install.sh DIR        uses .deb files already saved in DIR (offline install)
set -euo pipefail
cd "$(dirname "$0")"

VER="5.0+git20260123.5f7be68d-11"
URL="https://github.com/radxa-pkg/aic8800/releases/download/${VER/+/%2B}"
declare -A SHA256=(
  [aic8800-firmware_${VER}_all.deb]=b8e6d136ad31ac653d363fc48e5c62c85d7b9009daddfdecec1483eea17ca67a
  [aic8800-usb-dkms_${VER}_all.deb]=dde3b62d53d5d016e7b808ae1bbcb225836140a92638a50949e719dc4da33d44
)

if [ $# -ge 1 ]; then
  DIR=$(realpath "$1")
else
  DIR=$(mktemp -d)
  for f in "${!SHA256[@]}"; do
    echo "Downloading $f"
    curl -fL --proto '=https' -o "$DIR/$f" "$URL/${f/+/%2B}"
  done
fi
for f in "${!SHA256[@]}"; do
  echo "${SHA256[$f]}  $DIR/$f" | sha256sum -c -
done

sudo apt-get install -y usb-modeswitch dkms "linux-headers-$(uname -r)" \
  "$DIR/aic8800-firmware_${VER}_all.deb" "$DIR/aic8800-usb-dkms_${VER}_all.deb"
sudo install -m 644 70-aic8800d80-aliexpress.rules /etc/udev/rules.d/
sudo udevadm control --reload-rules
dkms status | grep aic8800 || true
echo "Done. Unplug the dongle and plug it back in."
