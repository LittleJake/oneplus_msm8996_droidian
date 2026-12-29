#!/usr/bin/env bash
# Reproducible helper: builds a clean OnePlus 3 Droidian API 30 rootfs zip
# from the official Droidian generic rootfs zip, overlay/, and patches/.
# Requires: root, loop mount support, qemu-user-static, e2fsprogs, zip, unzip, patch.
set -euo pipefail

OFFICIAL_ZIP="${1:?Usage: $0 <official-droidian-rootfs.zip> <output.zip> [work_dir]}"
OUT_ZIP="${2:?Usage: $0 <official-droidian-rootfs.zip> <output.zip> [work_dir]}"
WORK="${3:-/var/tmp/op3-rootfs-build}"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "This script requires running on Linux (e.g. WSL2) with qemu-aarch64-static."
echo "Repo: $REPO_DIR"
echo "Official zip: $OFFICIAL_ZIP"
echo "Output zip: $OUT_ZIP"
echo "Work dir: $WORK"

rm -rf "$WORK"
mkdir -p "$WORK/ziproot" "$WORK/mnt"
unzip -o "$OFFICIAL_ZIP" -d "$WORK/ziproot"

IMG="$WORK/ziproot/data/rootfs.img"
truncate -s +512M "$IMG"
e2fsck -fy "$IMG"
resize2fs "$IMG"

cleanup() {
  for d in dev/pts dev proc sys; do
    mountpoint -q "$WORK/mnt/$d" && umount -l "$WORK/mnt/$d" || true
  done
  mountpoint -q "$WORK/mnt" && umount "$WORK/mnt" || true
}
trap cleanup EXIT

mount -o loop "$IMG" "$WORK/mnt"

# Copy overlay
cp -a "$REPO_DIR/overlay/." "$WORK/mnt/"
# Copy GTK settings to existing droidian home if present
if [ -d "$WORK/mnt/home/droidian" ]; then
  mkdir -p "$WORK/mnt/home/droidian/.config/gtk-3.0" "$WORK/mnt/home/droidian/.config/gtk-4.0"
  cp -f "$REPO_DIR/overlay/etc/skel/.config/gtk-3.0/settings.ini" "$WORK/mnt/home/droidian/.config/gtk-3.0/settings.ini"
  cp -f "$REPO_DIR/overlay/etc/skel/.config/gtk-4.0/settings.ini" "$WORK/mnt/home/droidian/.config/gtk-4.0/settings.ini"
fi

# Permissions
chmod 0755 "$WORK/mnt/usr/bin/droid-get-bt-address.sh"            "$WORK/mnt/usr/local/bin/move-home"            "$WORK/mnt/usr/local/bin/op3-persist-display"            "$WORK/mnt/usr/local/bin/op3-power-profile"            "$WORK/mnt/usr/local/sbin/dhcpd"            "$WORK/mnt/usr/local/sbin/op3-perf-tune.sh"            "$WORK/mnt/usr/local/sbin/op3-power-profile-apply"
chmod 0440 "$WORK/mnt/etc/sudoers.d/op3-power-profile"
chown root:root "$WORK/mnt/etc/sudoers.d/op3-power-profile"

# Apply patches
patch -p1 -d "$WORK/mnt/usr/sbin" < "$REPO_DIR/patches/mtp-server/mtp-configfs-bcddevice.patch"
patch -p1 -d "$WORK/mnt/usr/lib/ofono2mm" < "$REPO_DIR/patches/ofono2mm/ofono2mm-op3-fixes.patch"

# Chroot customization
cp /usr/bin/qemu-aarch64-static "$WORK/mnt/usr/bin/"
if [ -L "$WORK/mnt/etc/resolv.conf" ] || [ -f "$WORK/mnt/etc/resolv.conf" ]; then
  mv "$WORK/mnt/etc/resolv.conf" "$WORK/mnt/etc/resolv.conf.op3bak"
fi
cp /etc/resolv.conf "$WORK/mnt/etc/resolv.conf"

mount --bind /dev "$WORK/mnt/dev"
mount --bind /dev/pts "$WORK/mnt/dev/pts"
mount -t proc proc "$WORK/mnt/proc"
mount -t sysfs sysfs "$WORK/mnt/sys"

chroot "$WORK/mnt" /usr/bin/env -i HOME=/root PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin DEBIAN_FRONTEND=noninteractive /bin/bash -e <<'CHROOT'
apt-get update
apt-get install -y --no-install-recommends e2fsprogs rsyslog openssh-server
visudo -cf /etc/sudoers.d/op3-power-profile
glib-compile-schemas /usr/share/glib-2.0/schemas
python3 -m py_compile /usr/lib/ofono2mm/main.py /usr/lib/ofono2mm/ofono2mm/mm_modem.py /usr/lib/ofono2mm/ofono2mm/mm_sim.py /usr/local/bin/op3-persist-display /usr/local/bin/op3-power-profile
systemctl enable ssh.service rsyslog.service op3-perf-tune.service op3-power-profile.service wifi-fix.service double-tap.service || true
mkdir -p /etc/systemd/user/default.target.wants
ln -sf /etc/systemd/user/op3-persist-display.service /etc/systemd/user/default.target.wants/op3-persist-display.service
ln -sf /etc/systemd/user/op3-power-profile-sync.service /etc/systemd/user/default.target.wants/op3-power-profile-sync.service
systemctl mask fstrim.service fstrim.timer lxc-net.service || true
if id droidian >/dev/null 2>&1; then
  chown droidian:droidian /etc/phosh/phoc.ini
  chown -R droidian:droidian /home/droidian
fi
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*
CHROOT

rm -f "$WORK/mnt/etc/resolv.conf"
if [ -e "$WORK/mnt/etc/resolv.conf.op3bak" ] || [ -L "$WORK/mnt/etc/resolv.conf.op3bak" ]; then
  mv "$WORK/mnt/etc/resolv.conf.op3bak" "$WORK/mnt/etc/resolv.conf"
fi
rm -f "$WORK/mnt/usr/bin/qemu-aarch64-static"

cleanup
e2fsck -fy "$IMG"

rm -f "$OUT_ZIP"
(cd "$WORK/ziproot" && zip -r -1 "$OUT_ZIP" .)
echo "Done: $OUT_ZIP"
