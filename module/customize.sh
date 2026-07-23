#!/system/bin/sh
#
# Magisk module installer — customize.sh
# Runs during module installation (sourced by update-binary).
# Magisk provides $ARCH (arm, arm64, x86, x64, riscv64)
# and $MODPATH (target install path).
#

# If we have an arch-specific binary available, use it
ARCH_BIN="$MODPATH/bin/florida-$ARCH"
UNIVERSAL_BIN="$MODPATH/bin/florida-server"

if [ -f "$ARCH_BIN" ]; then
    rm -f "$UNIVERSAL_BIN"
    cp "$ARCH_BIN" "$UNIVERSAL_BIN"
    chmod 755 "$UNIVERSAL_BIN"
    rm -f "$ARCH_BIN"
    ui_print "[-] Selected $ARCH binary"
elif [ -f "$UNIVERSAL_BIN" ]; then
    chmod 755 "$UNIVERSAL_BIN"
    ui_print "[-] Using pre-packaged binary"
else
    ui_print "[!] WARNING: No Florida Server binary found for $ARCH!"
    ui_print "[!] Check if the correct architecture package was flashed."
fi

ui_print "[-] Magisk Florida Server installed successfully"
