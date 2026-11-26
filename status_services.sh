#!/bin/bash
echo "========================================================"
echo "   Checking Status: Antigravity Bridge, Music & Bot"
echo "========================================================"

get_pid() {
    local port="$1"
    local pattern="$2"
    local pid=""
    if [ -n "$port" ] && command -v lsof &>/dev/null; then
        pid=$(lsof -t -i:"$port" 2>/dev/null | head -n 1)
    fi
    if [ -z "$pid" ] && command -v pgrep &>/dev/null; then
        pid=$(pgrep -f "$pattern" 2>/dev/null | head -n 1)
    fi
    echo "$pid"
}

# Check Bridge
echo -e "\n[AGY OpenAI Bridge Server]"
BRIDGE_PID=$(get_pid 8001 "openai_agy_bridge.py")
if [ -n "$BRIDGE_PID" ]; then
    echo "  Status : RUNNING (PID: $BRIDGE_PID on Port 8001)"
    curl -s http://localhost:8001/ 2>/dev/null || echo "  Health : Server warming up"
    echo ""
else
    echo "  Status : STOPPED"
fi

# Check Music Player
echo -e "\n[PC Music Player Server]"
MUSIC_PID=$(get_pid 8002 "music_player_server.js")
if [ -n "$MUSIC_PID" ]; then
    echo "  Status : RUNNING (PID: $MUSIC_PID on Port 8002)"
else
    echo "  Status : STOPPED"
fi

# Check Bot
echo -e "\n[Telegram Bot]"
BOT_PID=$(get_pid "" "telegram_bot.py")
if [ -n "$BOT_PID" ]; then
    echo "  Status : RUNNING (PID: $BOT_PID)"
else
    echo "  Status : STOPPED"
fi

echo "========================================================"
