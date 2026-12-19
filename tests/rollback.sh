#!/bin/bash
# Exercise a relocated copy with fake package management. Never run as root.
set -euo pipefail
[[ $EUID != 0 ]] || exit 1
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export TEST_ROOT=$tmp
mkdir -p "$tmp/bin" "$tmp/files" "$tmp/state"
export PATH="$tmp/bin:$PATH"
printf '#!/bin/sh\necho 0\n' > "$tmp/bin/id"
cat > "$tmp/bin/apt-get" <<'EOF'
#!/bin/sh
echo "$@" > "$TEST_ROOT/called"
exit "${APT_RESULT:-0}"
EOF
chmod +x "$tmp/bin/"*
sed 's|^STATE=.*|STATE=$TEST_ROOT/state|' uninstall-desktop.sh > "$tmp/undo"
sed 's| /etc/| "$TEST_ROOT"/etc/|g; s| /usr/| "$TEST_ROOT"/usr/|g' desktop-files.sh > "$tmp/desktop-files.sh"
STATE=$tmp/state
HERE=$tmp
. "$tmp/desktop-files.sh"
seed() {
  printf 'new\n' > "$tmp/files/$2"
  [[ $3 == "$tmp/"* ]] || exit 1
}
desktop_files seed
file=$tmp/etc/X11/xorg.conf.d/20-jh7110-display.conf
mkdir -p "$(dirname "$file")"
echo original > "$file"
chmod 600 "$file"
link=$tmp/usr/local/bin/jh7110-display-setup
mkdir -p "$(dirname "$link")"
ln -s old-target "$link"
for pass in 1 2; do
  desktop_files save_original
  desktop_files install_setting
  [[ $(cat "$file") == new ]]
done
list=$STATE/installed-packages
for kind in missing empty invalid; do
  if [[ $kind == empty ]]; then touch "$list"; fi
  if [[ $kind == invalid ]]; then echo '-y' > "$list"; fi
  if bash "$tmp/undo"; then exit 1; fi
  [[ ! -e $tmp/called && $(cat "$file") == new ]]
done
printf 'xfce4\nmousepad\n' > "$list"
if APT_RESULT=1 bash "$tmp/undo"; then exit 1; fi
[[ -f $list && $(cat "$file") == new ]]
bash "$tmp/undo"
[[ $(cat "$tmp/called") == 'purge -- xfce4 mousepad' ]]
[[ $(cat "$file") == original && $(stat -c %a "$file") == 600 ]]
[[ $(readlink "$link") == old-target ]]
[[ ! -e $tmp/etc/profile.d/jh7110-desktop.sh && ! -d $STATE ]]
