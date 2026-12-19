#!/bin/bash
# Install a lightweight XFCE desktop (X11, LightDM login screen) on a StarFive VisionFive 2
# running Ubuntu 24.04 with the HDMI kernel from jh7110-hdmi-ubuntu-24.04.
#
#   sudo ./install-desktop.sh [--restart]
#
# Afterwards the login screen appears on the HDMI monitor, now and on every boot.
# Running it again is safe. If someone is logged in to the desktop, the login screen is only
# restarted (logging them out) with --restart; otherwise the changes apply at the next login.
# Undo with: sudo ./uninstall-desktop.sh
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
STATE=/var/lib/jh7110-desktop

[ "$(id -u)" = 0 ] || { echo "Run this with sudo."; exit 1; }
if [ ! -e /dev/dri/card0 ]; then
  echo "No display device (/dev/dri/card0): boot the HDMI kernel first."
  echo "See https://github.com/jtpsinc/jh7110-hdmi-ubuntu-24.04"
  exit 1
fi

PACKAGES=(
  # X server (the generic modesetting driver is part of xserver-xorg-core) and input
  xserver-xorg-core xserver-xorg-input-libinput x11-xserver-utils
  # XFCE desktop, terminal, notifications, screenshots, text editor, image viewer
  xfce4 xfce4-terminal xfce4-notifyd xfce4-screenshooter mousepad ristretto
  # login screen
  lightdm lightdm-gtk-greeter
  # session bits XFCE expects, fonts and icons
  dbus-x11 at-spi2-core fonts-dejavu-core elementary-xfce-icon-theme adwaita-icon-theme
  # web browser (Firefox and Chromium are not packaged for riscv64 in Ubuntu 24.04)
  epiphany-browser
  # sound: the PipeWire sound server (with its PulseAudio and ALSA interfaces, which the panel's
  # volume control and most programs use) and a volume-control window
  pipewire pipewire-pulse pipewire-alsa wireplumber pavucontrol
)

mkdir -p "$STATE"
. "$HERE/desktop-files.sh"
# Save before apt can add package defaults.
desktop_files save_original
dpkg-query -W -f '${Package}\n' | sort > "$STATE/packages-before"

echo "== installing ${#PACKAGES[@]} packages and their dependencies (no recommends)"
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${PACKAGES[@]}"

# Remember exactly which packages this script added (this run and earlier ones, but not packages
# installed by other means in between), so uninstall-desktop.sh removes only those
dpkg-query -W -f '${Package}\n' | sort > "$STATE/packages-after"
touch "$STATE/installed-packages"
comm -13 "$STATE/packages-before" "$STATE/packages-after" | sort -u - "$STATE/installed-packages" \
  > "$STATE/installed-packages.new"
mv "$STATE/installed-packages.new" "$STATE/installed-packages"
echo "== $(comm -13 "$STATE/packages-before" "$STATE/packages-after" | wc -l) packages added this time," \
     "$(wc -l < "$STATE/installed-packages") in total (list: $STATE/installed-packages)"

echo "== desktop and sound settings"
desktop_files install_setting

echo "== starting the login screen"
systemctl set-default graphical.target
systemctl enable lightdm 2>/dev/null || true
if loginctl list-sessions --no-legend | awk '$4 == "seat0" && $3 != "lightdm"' | grep -q . \
   && [ "${1:-}" != "--restart" ]; then
  echo "Someone is logged in to the desktop, so the login screen was not restarted."
  echo "The changes apply after logging out (or rerun with --restart, which logs them out)."
else
  systemctl restart display-manager || systemctl restart lightdm
  sleep 5
  systemctl is-active lightdm
fi
echo "DESKTOP INSTALLED"
