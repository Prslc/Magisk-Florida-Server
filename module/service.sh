#!/system/bin/sh
MODDIR=${0%/*}

# Wait for full boot completion before starting
resetprop -w sys.boot_completed 0

if [ -f "$MODDIR/utils.sh" ]; then
    . "$MODDIR/utils.sh"
    start_server
fi