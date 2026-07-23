#!/system/bin/sh

MODDIR=${0%/*}
PROP_FILE="$MODDIR/module.prop"
EXECUTABLE="$MODDIR/bin/florida-server"
PID_FILE="$MODDIR/florida.pid"
BASE_DESC="Florida Server — on-device dynamic instrumentation"

get_prop() {
    local key="$1"
    local default="${2:-}"
    local value
    value=$(grep "^${key}=" "$PROP_FILE" 2>/dev/null | head -1 | cut -d'=' -f2-)
    echo "${value:-$default}"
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
        sed "s/^description=.*/description=[ $status ] $BASE_DESC/" "$PROP_FILE" > "${PROP_FILE}.tmp" \
            && mv "${PROP_FILE}.tmp" "$PROP_FILE"
    fi
}

start_server() {
    local pid
    if pid=$(get_pid); then
        update_status "Running (PID: $pid)"
        return 0
    fi

    if [ ! -f "$EXECUTABLE" ]; then
        update_status "Error: Binary missing"
        return 1
    fi

    local port
    port=$(get_prop "port" "27042")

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
            update_status "Failed to start"
            return 1
        fi
    done

    update_status "Running (PID: $new_pid)"
    return 0
}

stop_server() {
    local pid
    if ! pid=$(get_pid); then
        update_status "Not running"
        return 0
    fi

    kill "$pid" 2>/dev/null

    local waited=0
    while [ $waited -lt 3 ]; do
        sleep 1
        waited=$((waited + 1))
        if ! kill -0 "$pid" 2>/dev/null; then
            rm -f "$PID_FILE"
            update_status "Stopped"
            return 0
        fi
    done

    kill -9 "$pid" 2>/dev/null
    sleep 1
    rm -f "$PID_FILE"
    update_status "Stopped"
    return 0
}