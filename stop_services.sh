#!/bin/bash
# Stop Antigravity Bridge, Music Player & Telegram Bot for Linux / macOS
echo "========================================================"
echo "   Stopping Antigravity Bridge, Music & Telegram Bot"
echo "========================================================"

get_pids() {
    local port="$1"
    local pattern="$2"
    local pids=""
    if [ -n "$port" ] && command -v lsof &>/dev/null; then
        pids=$(lsof -t -i:"$port" 2>/dev/null)
    fi
    if [ -z "$pids" ] && command -v pgrep &>/dev/null; then
        pids=$(pgrep -f "$pattern" 2>/dev/null)
    fi
    echo "$pids"
}

stop_target() {
    local name="$1"
    local pids="$2"
    if [ -n "$pids" ]; then
        echo "Stopping $name (PID: $pids)..."
        kill $pids 2>/dev/null || true
        sleep 1
        kill -9 $pids 2>/dev/null || true
        echo "✓ $name stopped."
    else
        echo "$name is not running."
    fi
}

stop_target "AGY Bridge" "$(get_pids 8001 'openai_agy_bridge.py')"
stop_target "Music Player Server" "$(get_pids 8002 'music_player_server.js')"
stop_target "Telegram Bot" "$(get_pids '' 'telegram_bot.py')"

echo "========================================================"
echo "   All services stopped."
echo "========================================================"
