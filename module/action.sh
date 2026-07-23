#!/system/bin/sh
MODDIR=${0%/*}

if [ -f "$MODDIR/utils.sh" ]; then
    . "$MODDIR/utils.sh"
    
    PID=$(get_pid)
    if [ -n "$PID" ]; then
        echo "[*] Stopping Florida Server..."
        stop_server
        echo "[+] Service stopped."
    else
        echo "[*] Starting Florida Server..."
        start_server
        echo "[+] Service started."
    fi
fi