#!/bin/bash
# Run with sudo from a text console or SSH after logging out of XFCE.
set -euo pipefail
STATE=/var/lib/jh7110-desktop
[ "$(id -u)" = 0 ] || { echo "Run this with sudo."; exit 1; }
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/desktop-files.sh"

list="$STATE/installed-packages"
if [[ ! -f $list || ! -s $list ]]; then
  echo "Missing or empty $list. No changes made. Review installed packages manually." >&2
  exit 1
fi
mapfile -t packages < "$list"
for pkg in "${packages[@]}"; do
  if [[ ! $pkg =~ ^[a-z0-9][a-z0-9.+-]+$ ]]; then
    echo "Invalid package record in $list. No changes made." >&2
    exit 1
  fi
done

# Let apt ask first. Keep the backups if the purge or a restore fails.
apt-get purge -- "${packages[@]}"
desktop_files restore_setting
rm -rf "$STATE"
echo "UNINSTALL DONE"
