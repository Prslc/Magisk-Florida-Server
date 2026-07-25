#!/system/bin/sh

BINARY="$MODPATH/bin/florida-server"

if [ -f "$BINARY" ]; then
    chmod 755 "$BINARY"
    ui_print "[-] Magisk Florida Server installed successfully"
else
    ui_print "[!] WARNING: No Florida Server binary found!"
    ui_print "[!] Check if the correct architecture package was flashed."
fi