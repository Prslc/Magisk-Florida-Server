#!/system/bin/sh
MODDIR=${0%/*}

# The server is NOT started automatically on boot. Only refresh the module
# description so it shows the real state instead of the last manual toggle.
if [ -f "$MODDIR/utils.sh" ]; then
    . "$MODDIR/utils.sh"
    update_status "$(get_status)"
fi
