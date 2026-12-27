#!/usr/bin/env bash
# RheaOS: a light Arch-based live distro with my niri setup.
# Needs niri-setup.sh and train-carriage.jpg in the same folder.
# Run on Arch Linux with:  sudo bash rheaos.sh
set -euo pipefail

NAME="rheaos"          # change this to rename your distro (lowercase, no spaces)
PROFILE="$PWD/$NAME-profile"
ROOT="$PROFILE/airootfs"

if [[ $EUID -ne 0 ]]; then echo "Run me with: sudo bash rheaos.sh"; exit 1; fi

pacman -S --needed --noconfirm archiso

# Start from Arch's official installer image settings
rm -rf "$PROFILE"
cp -r /usr/share/archiso/configs/releng "$PROFILE"
sed -i "s/^iso_name=.*/iso_name=\"$NAME\"/" "$PROFILE/profiledef.sh"
echo "$NAME" > "$ROOT/etc/hostname"

# Apps to include (add your own here, one per line)
cat >> "$PROFILE/packages.x86_64" <<EOF

niri
xwayland-satellite
waybar
fuzzel
alacritty
mako
swaylock
swaybg
xdg-desktop-portal-gnome
xdg-desktop-portal-gtk
wireplumber
pipewire
pipewire-pulse
brightnessctl
playerctl
noto-fonts
matugen
sddm
networkmanager
firefox
EOF

# A "live" user that logs in automatically
mkdir -p "$ROOT/etc/sysusers.d" "$ROOT/etc/tmpfiles.d" "$ROOT/etc/sudoers.d"
echo 'u live 1000 "Live User" /home/live /bin/bash
m live wheel' > "$ROOT/etc/sysusers.d/live.conf"
# Give the live user a copy of the niri setup at boot
cat > "$ROOT/etc/tmpfiles.d/live.conf" <<EOF
C /home/live 0700 live live - /usr/share/$NAME/home
Z /home/live - live live -
z /home/live/.local/bin/set-wallpaper 0755 live live -
EOF
echo '%wheel ALL=(ALL:ALL) NOPASSWD: ALL' > "$ROOT/etc/sudoers.d/live"
echo 'file_permissions["/etc/sudoers.d/live"]="0:0:440"' >> "$PROFILE/profiledef.sh"
# Show the name RheaOS in the system and the boot menu
mkdir -p "$ROOT/usr/share/$NAME"
printf 'NAME="RheaOS"\nPRETTY_NAME="RheaOS"\nID=rheaos\nID_LIKE=arch\n' > "$ROOT/usr/share/$NAME/os-release"
echo "L+ /etc/os-release - - - - /usr/share/$NAME/os-release" > "$ROOT/etc/tmpfiles.d/os-name.conf"
grep -rl 'Arch Linux install medium' "$PROFILE/efiboot" "$PROFILE/syslinux" "$PROFILE/grub" |
  xargs -r sed -i 's/Arch Linux install medium/RheaOS/g'

# Log in instantly, without stopping at the login screen
mkdir -p "$ROOT/etc/sddm.conf.d"
printf '[Autologin]\nUser=live\nSession=niri\n' > "$ROOT/etc/sddm.conf.d/autologin.conf"

# Login screen (after logging out): user "live", password "live"
cat > "$ROOT/etc/systemd/system/live-password.service" <<'EOF'
[Unit]
After=systemd-sysusers.service
Before=display-manager.service

[Service]
Type=oneshot
ExecStart=/bin/sh -c 'echo live:live | chpasswd'
EOF

# Run my niri setup into a folder inside the image instead of this PC's home.
# The fake "sudo" skips its package install, because the list above covers that.
pacman -S --needed --noconfirm niri matugen
STAGE="$ROOT/usr/share/$NAME/home"
FAKE="$(mktemp -d)"
printf '#!/bin/sh\nexit 0\n' > "$FAKE/sudo"
chmod +x "$FAKE/sudo"
mkdir -p "$STAGE"
env -u XDG_CONFIG_HOME -u NIRI_SOCKET HOME="$STAGE" PATH="$FAKE:$PATH" \
  bash "$PWD/niri-setup.sh" "$PWD/train-carriage.jpg"
rm -rf "$FAKE"

# Start the desktop and use NetworkManager for Wi-Fi
SYSTEMD="$ROOT/etc/systemd/system"
find "$SYSTEMD" \( -name 'systemd-networkd*' -o -name 'iwd.service' \) -prune -exec rm -rf {} +
mkdir -p "$SYSTEMD/multi-user.target.wants"
ln -sf /usr/lib/systemd/system/graphical.target "$SYSTEMD/default.target"
ln -sf /usr/lib/systemd/system/sddm.service "$SYSTEMD/display-manager.service"
ln -sf /usr/lib/systemd/system/NetworkManager.service "$SYSTEMD/multi-user.target.wants/NetworkManager.service"
ln -sf ../live-password.service "$SYSTEMD/multi-user.target.wants/live-password.service"

# Build the ISO
rm -rf "$PWD/work-$NAME"
mkarchiso -v -r -w "$PWD/work-$NAME" -o "$PWD/out" "$PROFILE"

echo "Done! Your ISO is in $PWD/out"
