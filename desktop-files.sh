#!/bin/bash
# Shared by both scripts. Keep the original snapshot across upgrades.
desktop_files() {
  "$1" 644 20-jh7110-display.conf /etc/X11/xorg.conf.d/20-jh7110-display.conf
  "$1" 755 jh7110-display-setup /usr/local/bin/jh7110-display-setup
  "$1" 644 50-jh7110.conf /etc/lightdm/lightdm.conf.d/50-jh7110.conf
  "$1" 644 xfwm4.xml /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml
  "$1" 644 jh7110-desktop.sh /etc/profile.d/jh7110-desktop.sh
  "$1" 644 51-jh7110-outputs.lua /etc/wireplumber/main.lua.d/51-jh7110-outputs.lua
}

save_original() {
  local dir="$STATE/original/$2" dest=$3
  [[ ! -d $dir ]] || return 0
  mkdir -p "$STATE/original"
  local tmp
  tmp=$(mktemp -d "$STATE/original/.save.XXXXXXXX")
  if [[ -L $dest || -f $dest ]]; then
    cp -a -- "$dest" "$tmp/file"
  elif [[ -e $dest ]]; then
    echo "Unexpected file type at $dest" >&2
    exit 1
  else
    touch "$tmp/absent"
  fi
  mv -T "$tmp" "$dir"
}

install_setting() {
  local dir="$STATE/original/$2"
  [[ -f $dir/absent || -f $dir/file || -L $dir/file ]] || exit 1
  install -D -m "$1" "$HERE/files/$2" "$3"
}

restore_setting() {
  local dir="$STATE/original/$2" dest=$3
  if [[ -L $dir/file || -f $dir/file ]]; then
    mkdir -p "$(dirname "$dest")"
    cp -aT --remove-destination -- "$dir/file" "$dest"
  elif [[ -f $dir/absent ]]; then
    rm -f -- "$dest"
  else
    echo "No original record for $dest. Leaving it alone."
  fi
}
