#!/system/bin/sh
MODDIR=${0%/*}

if [ -f "$MODDIR/utils.sh" ]; then
    . "$MODDIR/utils.sh"

    if find_pid >/dev/null; then
        echo "[*] Stopping Florida Server..."
        stop_server
        echo "[+] Service stopped."
    else
        echo "[*] Starting Florida Server..."
        if start_server; then
            echo "[+] Service started."
        else
            echo "[!] Failed: $(get_status)"
        fi
    fi

    echo "[-] Status: $(get_status)"
fi
