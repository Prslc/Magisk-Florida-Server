#!/system/bin/sh

MODDIR=${0%/*}
PROP_FILE="$MODDIR/module.prop"
EXECUTABLE="$MODDIR/bin/florida-server"
LOGFILE="$MODDIR/florida.log"
BASE_DESC="Florida dynamic instrumentation server"

get_prop() {
    local key="$1"
    local default="${2:-}"
    local value
    value=$(grep "^${key}=" "$PROP_FILE" 2>/dev/null | head -1 | cut -d'=' -f2-)
    echo "${value:-$default}"
}

get_port() {
    local port
    port=$(get_prop "port" "27042")
    case "$port" in
        ''|*[!0-9]*) port="27042" ;;
    esac
    echo "$port"
}

# Check /proc/net/tcp for a LISTEN socket on the given port.
# Returns 0 (port is in use) or 1 (free).
port_in_use() {
    local port="$1"
    local hex_port
    hex_port=$(printf '%04X' "$port")
    grep -qE "[0-9A-F]{8}:${hex_port} [0-9A-F]{8}:[0-9A-F]{4} 0A " /proc/net/tcp /proc/net/tcp6 2>/dev/null
}

# Is $1 the PID of our server? Zombies have an empty cmdline, so they are
# rejected here instead of being mistaken for a live process by kill -0.
is_server_pid() {
    local pid="$1"
    local name
    [ -n "$pid" ] || return 1
    # The group keeps a "file vanished mid-scan" redirection error off stderr.
    name=$({ tr '\000' '\n' < "/proc/$pid/cmdline" | head -n 1; } 2>/dev/null)
    [ -n "$name" ] && [ "$name" = "$EXECUTABLE" ]
}

# Find the server by its exact argv[0], not by a pid file. A pid file can
# survive a reboot and point at an unrelated process that reused the PID.
find_pid() {
    local pid
    if command -v pidof >/dev/null 2>&1; then
        for pid in $(pidof "${EXECUTABLE##*/}" 2>/dev/null); do
            if is_server_pid "$pid"; then
                echo "$pid"
                return 0
            fi
        done
        return 1
    fi

    for pid in /proc/[0-9]*; do
        pid=${pid##*/}
        if is_server_pid "$pid"; then
            echo "$pid"
            return 0
        fi
    done
    return 1
}

# Current description without a previous "[status] " prefix, so the status
# can be refreshed repeatedly without losing the base text.
description_base() {
    local desc
    desc=$(get_prop "description" "$BASE_DESC")
    case "$desc" in
        \[*\]\ *) desc=${desc#*] } ;;
    esac
    [ -n "$desc" ] || desc="$BASE_DESC"
    echo "$desc"
}

# Rewrite only the description= line. No sed: status text is data here, not
# a regular expression replacement, so characters like & / \ cannot corrupt
# module.prop or leak into the description.
update_status() {
    local status="$1"
    local desc line found=""
    local tmp="${PROP_FILE}.tmp"

    [ -f "$PROP_FILE" ] || return 0

    desc="[$status] $(description_base)"

    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            description=*)
                printf 'description=%s\n' "$desc"
                found=1
                ;;
            *)
                printf '%s\n' "$line"
                ;;
        esac
    done < "$PROP_FILE" > "$tmp"

    if [ -z "$found" ]; then
        printf 'description=%s\n' "$desc" >> "$tmp"
    fi

    mv "$tmp" "$PROP_FILE"
}

get_status() {
    local pid port

    if [ ! -f "$EXECUTABLE" ]; then
        echo "No binary"
        return 0
    fi

    if pid=$(find_pid); then
        echo "Running"
        return 0
    fi

    port=$(get_port)
    if port_in_use "$port"; then
        echo "Port $port in use"
        return 0
    fi

    echo "Idle"
}

start_server() {
    local pid port new_pid waited=0

    if pid=$(find_pid); then
        update_status "Running"
        return 0
    fi

    if [ ! -f "$EXECUTABLE" ]; then
        update_status "No binary"
        return 1
    fi

    port=$(get_port)

    if port_in_use "$port"; then
        update_status "Port $port in use"
        return 1
    fi

    chmod 755 "$EXECUTABLE"
    nohup "$EXECUTABLE" -l "0.0.0.0:${port}" > "$LOGFILE" 2>&1 &
    new_pid=$!

    # Require both a live process and a listening socket before reporting
    # success; a process that stays alive but never binds is not "Running".
    while [ "$waited" -lt 5 ]; do
        sleep 1
        waited=$((waited + 1))
        if ! is_server_pid "$new_pid"; then
            update_status "Died"
            return 1
        fi
        if port_in_use "$port"; then
            update_status "Running"
            return 0
        fi
    done

    update_status "Timeout"
    return 1
}

stop_server() {
    local pid waited=0

    if ! pid=$(find_pid); then
        update_status "$(get_status)"
        return 0
    fi

    kill "$pid" 2>/dev/null

    while [ "$waited" -lt 3 ]; do
        sleep 1
        waited=$((waited + 1))
        if ! is_server_pid "$pid"; then
            update_status "Idle"
            return 0
        fi
    done

    kill -9 "$pid" 2>/dev/null
    sleep 1
    update_status "$(get_status)"
    return 0
}
