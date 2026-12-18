#!/bin/bash
# Remove the desktop installed by install-desktop.sh and go back to a text console.
#   sudo ./uninstall-desktop.sh
# Removes exactly the packages install-desktop.sh added (apt shows the list and asks first),
# plus the settings files it installed. Your home folder and its XFCE settings are left alone.
set -euo pipefail
STATE=/var/lib/jh7110-desktop
[ "$(id -u)" = 0 ] || { echo "Run this with sudo."; exit 1; }

systemctl stop display-manager 2>/dev/null || true
rm -f /etc/X11/xorg.conf.d/20-jh7110-display.conf \
      /etc/lightdm/lightdm.conf.d/50-jh7110.conf \
      /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml \
      /etc/profile.d/jh7110-desktop.sh \
      /etc/wireplumber/main.lua.d/51-jh7110-outputs.lua \
      /usr/local/bin/jh7110-display-setup

if [ -s "$STATE/installed-packages" ]; then
  # shellcheck disable=SC2046
  apt-get purge $(cat "$STATE/installed-packages")
else
  echo "No package list in $STATE; removing only the login screen and XFCE itself."
  apt-get purge lightdm lightdm-gtk-greeter xfce4 xfce4-session
  apt-get autoremove --purge
fi
rm -rf "$STATE"
echo "UNINSTALL DONE"
