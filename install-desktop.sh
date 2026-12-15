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
)

mkdir -p "$STATE"
# The package list from before the first run, so reruns still know what was added in total
[ -f "$STATE/packages-before" ] || dpkg-query -W -f '${Package}\n' | sort > "$STATE/packages-before"

echo "== installing ${#PACKAGES[@]} packages and their dependencies (no recommends)"
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${PACKAGES[@]}"

# Remember exactly which packages this script added, so uninstall-desktop.sh removes only those
dpkg-query -W -f '${Package}\n' | sort > "$STATE/packages-after"
comm -13 "$STATE/packages-before" "$STATE/packages-after" > "$STATE/installed-packages"
echo "== $(wc -l < "$STATE/installed-packages") packages added (list: $STATE/installed-packages)"

echo "== display settings for the JH7110"
install -D -m 644 "$HERE/files/20-jh7110-display.conf" /etc/X11/xorg.conf.d/20-jh7110-display.conf
install -D -m 755 "$HERE/files/jh7110-display-setup" /usr/local/bin/jh7110-display-setup
install -D -m 644 "$HERE/files/50-jh7110.conf" /etc/lightdm/lightdm.conf.d/50-jh7110.conf
install -D -m 644 "$HERE/files/xfwm4.xml" /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml
install -D -m 644 "$HERE/files/jh7110-desktop.sh" /etc/profile.d/jh7110-desktop.sh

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
