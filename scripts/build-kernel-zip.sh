#!/usr/bin/env bash
set -euo pipefail
BOOT_IMG="${1:?Usage: $0 <boot.img> <output.zip>}"
OUT_ZIP="${2:?Usage: $0 <boot.img> <output.zip>}"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/META-INF/com/google/android"

cp "$BOOT_IMG" "$TMP/boot.img"
SHA=$(sha256sum "$TMP/boot.img" | awk '{print $1}')
echo "$SHA  boot.img" > "$TMP/boot.img.sha256"

cat > "$TMP/META-INF/com/google/android/updater-script" <<'EOF'
# Dummy file; update-binary is a shell script.
EOF

cat > "$TMP/META-INF/com/google/android/update-binary" <<'EOF'
#!/sbin/sh
OUTFD=/proc/self/fd/$2
ZIP="$3"

ui_print() { echo -e "ui_print $1\nui_print" > "$OUTFD"; }
abort() { ui_print "ERROR: $*"; rm -rf /tmp/op3-boot; exit 1; }

ui_print " "
ui_print "========================================="
ui_print " OnePlus 3 (msm8996) Halium 11 Kernel"
ui_print " Ported by Neon High (Gemini) / LittleJake"
ui_print "========================================="
ui_print " "

BOOT_DEV=""
for p in /dev/block/bootdevice/by-name/boot /dev/block/platform/soc/624000.ufshc/by-name/boot /dev/block/by-name/boot; do
  if [ -e "$p" ]; then BOOT_DEV="$p"; break; fi
done
[ -n "$BOOT_DEV" ] || abort "Could not locate boot partition!"
ui_print "Target partition: $BOOT_DEV"

rm -rf /tmp/op3-boot
mkdir -p /tmp/op3-boot
unzip -o "$ZIP" boot.img boot.img.sha256 -d /tmp/op3-boot || abort "Failed to extract boot.img"

MAGIC=$(dd if=/tmp/op3-boot/boot.img bs=1 count=8 2>/dev/null)
[ "$MAGIC" = "ANDROID!" ] || abort "Invalid boot.img magic!"

if command -v sha256sum >/dev/null 2>&1; then
  EXPECTED=$(awk '{print $1}' /tmp/op3-boot/boot.img.sha256)
  ACTUAL=$(sha256sum /tmp/op3-boot/boot.img | awk '{print $1}')
  [ "$EXPECTED" = "$ACTUAL" ] || abort "SHA-256 mismatch!"
  ui_print "SHA-256 verified."
fi

ui_print "Flashing boot.img..."
dd if=/tmp/op3-boot/boot.img of="$BOOT_DEV" bs=4096 conv=fsync || abort "dd failed!"
sync
rm -rf /tmp/op3-boot
ui_print "Done! Reboot to start Halium 11 / Droidian."
exit 0
EOF
chmod 755 "$TMP/META-INF/com/google/android/update-binary"

rm -f "$OUT_ZIP"
(cd "$TMP" && zip -r -9 "$OUT_ZIP" .)
echo "Built $OUT_ZIP"
