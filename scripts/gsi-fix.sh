#!/bin/sh
# OnePlus 3/3T Droidian API 30 (Halium 11 / Linux 4.4) adaptation fix script
OUTFD="/proc/self/fd/$1"
USERNAME="droidian"

ui_print() { echo -e "ui_print $1\nui_print" > "$OUTFD"; }

if [ ! -f /data/rootfs.img ]; then
  ui_print "ERROR: /data/rootfs.img not found! Flash Droidian api30 zip first."
  exit 1
fi

mkdir -p /tmp/m

# Safely expand /data/rootfs.img to 90% of /data total size (4 MiB aligned; fallback 16 GiB)
CUR_SIZE="$(stat -c%s /data/rootfs.img 2>/dev/null || wc -c < /data/rootfs.img)"
DATA_TOTAL_KB="$(df -k /data 2>/dev/null | awk 'NR==2{print $2}')"
if [ -n "$DATA_TOTAL_KB" ] && [ "$DATA_TOTAL_KB" -gt 0 ] 2>/dev/null; then
  TARGET_MB=$(( (DATA_TOTAL_KB * 9 / 10 / 1024) / 4 * 4 ))
  TARGET_BYTES=$(( TARGET_MB * 1048576 ))
else
  TARGET_MB=16384
  TARGET_BYTES=17179869184
fi
if [ "$CUR_SIZE" -lt "$TARGET_BYTES" ]; then
  ui_print "Checking and resizing /data/rootfs.img to ${TARGET_MB}M (90% of /data)..."
  e2fsck -fy /data/rootfs.img
  resize2fs /data/rootfs.img "${TARGET_MB}M"
else
  ui_print "/data/rootfs.img is already >= ${TARGET_MB}M, skipping resize."
fi

mount /data/rootfs.img /tmp/m || { ui_print "ERROR: Failed to mount /data/rootfs.img"; exit 1; }

ui_print "Installing backlight & LED udev rules..."
mkdir -p /tmp/m/etc/udev/rules.d
cp -fp /data/gsi-fix/files/90-backlight.rules /tmp/m/etc/udev/rules.d/90-backlight.rules
chmod 0644 /tmp/m/etc/udev/rules.d/90-backlight.rules

# Update phoc scale only if config exists
PHOSH_CONFIG=/tmp/m/usr/share/phosh/phoc.ini
if [ -f "$PHOSH_CONFIG" ]; then
  ui_print "Adjusting display scale in phoc.ini..."
  sed -i 's/scale = 2/scale = 1/g' "$PHOSH_CONFIG"
  sed -i 's/scale = 3/scale = 2/g' "$PHOSH_CONFIG"
fi

# Systemd presets directory (fixes api28 typo: etc/systemd/system/system-preset -> etc/systemd/system-preset)
mkdir -p /tmp/m/etc/systemd/system /tmp/m/etc/systemd/system/graphical.target.wants /tmp/m/etc/systemd/system-preset

ui_print "Enabling double tap to wake service..."
cp -fp /data/gsi-fix/files/double-tap.service /tmp/m/etc/systemd/system/double-tap.service
chmod 0644 /tmp/m/etc/systemd/system/double-tap.service
ln -sf /etc/systemd/system/double-tap.service /tmp/m/etc/systemd/system/graphical.target.wants/double-tap.service
cp -fp /data/gsi-fix/files/10-double-tap.preset /tmp/m/etc/systemd/system-preset/10-double-tap.preset
chmod 0644 /tmp/m/etc/systemd/system-preset/10-double-tap.preset

ui_print "Enabling WiFi fwpath recovery service..."
cp -fp /data/gsi-fix/files/wifi-fix.service /tmp/m/etc/systemd/system/wifi-fix.service
chmod 0644 /tmp/m/etc/systemd/system/wifi-fix.service
ln -sf /etc/systemd/system/wifi-fix.service /tmp/m/etc/systemd/system/graphical.target.wants/wifi-fix.service
cp -fp /data/gsi-fix/files/00-wifi-fix.preset /tmp/m/etc/systemd/system-preset/00-wifi-fix.preset
chmod 0644 /tmp/m/etc/systemd/system-preset/00-wifi-fix.preset

ui_print "Installing Bluetooth board address helper..."
mkdir -p /tmp/m/usr/bin/droid
cp -fp /data/gsi-fix/files/droid-get-bt-address.sh /tmp/m/usr/bin/droid/droid-get-bt-address.sh
chmod 0755 /tmp/m/usr/bin/droid/droid-get-bt-address.sh

ui_print "Installing move-home helper..."
mkdir -p /tmp/m/usr/local/bin "/tmp/m/home/$USERNAME/.local/bin"
cp -fp /data/gsi-fix/files/move-home /tmp/m/usr/local/bin/move-home
cp -fp /data/gsi-fix/files/move-home "/tmp/m/home/$USERNAME/.local/bin/move-home"
chmod 0755 /tmp/m/usr/local/bin/move-home "/tmp/m/home/$USERNAME/.local/bin/move-home"
if [ -f "/tmp/m/home/$USERNAME/.bashrc" ] && ! grep -q '\$HOME/\.local/bin' "/tmp/m/home/$USERNAME/.bashrc"; then
  echo 'export PATH="$PATH:$HOME/.local/bin"' >> "/tmp/m/home/$USERNAME/.bashrc"
fi

ui_print "Enabling openssh-server and rsyslog if present..."
mkdir -p /tmp/m/etc/systemd/system/multi-user.target.wants
for svc in ssh.service rsyslog.service; do
  if [ -f "/tmp/m/usr/lib/systemd/system/$svc" ]; then
    ln -sf "/usr/lib/systemd/system/$svc" "/tmp/m/etc/systemd/system/multi-user.target.wants/$svc"
  elif [ -f "/tmp/m/lib/systemd/system/$svc" ]; then
    ln -sf "/lib/systemd/system/$svc" "/tmp/m/etc/systemd/system/multi-user.target.wants/$svc"
  fi
done

if [ -f /data/gsi-fix/files/20_op3-phosh-ui.gschema.override ]; then
  ui_print "Installing Phosh UI scale-to-fit & close-button override..."
  mkdir -p /tmp/m/usr/share/glib-2.0/schemas
  cp -fp /data/gsi-fix/files/20_op3-phosh-ui.gschema.override /tmp/m/usr/share/glib-2.0/schemas/20_op3-phosh-ui.gschema.override
  chmod 0644 /tmp/m/usr/share/glib-2.0/schemas/20_op3-phosh-ui.gschema.override
fi

ui_print "NOTE: Obsolete api28 apt repo/GPG and ofono.service override were intentionally omitted for API 30."
ui_print "First boot note: run 'move-home' once after first boot to use full /userdata storage."

sync
umount /tmp/m
rmdir /tmp/m 2>/dev/null || true
