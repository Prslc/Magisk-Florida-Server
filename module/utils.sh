#!/system/bin/sh

MODDIR=${0%/*}
PROP_FILE="$MODDIR/module.prop"
EXECUTABLE="$MODDIR/bin/florida-server"
PID_FILE="$MODDIR/florida.pid"
BASE_DESC="Florida dynamic instrumentation server"

get_prop() {
    local key="$1"
    local default="${2:-}"
    local value
    value=$(grep "^${key}=" "$PROP_FILE" 2>/dev/null | head -1 | cut -d'=' -f2-)
    echo "${value:-$default}"
}

# Check /proc/net/tcp for a LISTEN socket on the given port.
# Returns 0 (port is in use) or 1 (free).
port_in_use() {
    local port="$1"
    local hex_port
    hex_port=$(printf '%04X' "$port")
    grep -qE "[0-9A-F]{8}:${hex_port} [0-9A-F]{8}:[0-9A-F]{4} 0A " /proc/net/tcp /proc/net/tcp6 2>/dev/null
}

get_pid() {
    if [ -f "$PID_FILE" ]; then
        local pid
        pid=$(cat "$PID_FILE" 2>/dev/null)
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            echo "$pid"
            return 0
        fi
        rm -f "$PID_FILE"
    fi
    return 1
}

update_status() {
    local status="$1"
    if [ -f "$PROP_FILE" ]; then
        sed "s/^description=.*/description=[$status] $BASE_DESC/" "$PROP_FILE" > "${PROP_FILE}.tmp" \
            && mv "${PROP_FILE}.tmp" "$PROP_FILE"
    fi
}

start_server() {
    local pid
    if pid=$(get_pid); then
        update_status "Running"
        return 0
    fi

    if [ ! -f "$EXECUTABLE" ]; then
        update_status "No binary"
        return 1
    fi

    local port
    port=$(get_prop "port" "27042")

    if port_in_use "$port"; then
        update_status "Port $port in use"
        return 1
    fi

    chmod 755 "$EXECUTABLE"
    nohup "$EXECUTABLE" -l "0.0.0.0:${port}" > "$MODDIR/florida.log" 2>&1 &
    local new_pid=$!
    echo "$new_pid" > "$PID_FILE"

    local waited=0
    while [ $waited -lt 5 ]; do
        sleep 1
        waited=$((waited + 1))
        if ! kill -0 "$new_pid" 2>/dev/null; then
            rm -f "$PID_FILE"
            update_status "Died"
            return 1
        fi
    done

    update_status "Running"
    return 0
}

stop_server() {
    local pid
    if ! pid=$(get_pid); then
        update_status "Idle"
        return 0
    fi

    kill "$pid" 2>/dev/null

    local waited=0
    while [ $waited -lt 3 ]; do
        sleep 1
        waited=$((waited + 1))
        if ! kill -0 "$pid" 2>/dev/null; then
            rm -f "$PID_FILE"
            update_status "Idle"
            return 0
        fi
    done

    kill -9 "$pid" 2>/dev/null
    sleep 1
    rm -f "$PID_FILE"
    update_status "Idle"
    return 0
}