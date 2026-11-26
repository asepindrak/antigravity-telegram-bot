#!/bin/bash
# Antigravity Telegram Bot & Bridge Launcher for Linux / macOS
export PATH="$HOME/.gemini/antigravity-cli/bin:$HOME/.local/bin:$PATH"
cd "$(dirname "$0")"

# Detect Python (prefer .venv)
if [ -x ".venv/bin/python" ]; then
    PY=".venv/bin/python"
elif command -v python3 &>/dev/null; then
    PY="python3"
elif command -v python &>/dev/null; then
    PY="python"
else
    echo "Error: Python is not installed."
    exit 1
fi

# Load virtualenv if present
if [ -f ".venv/bin/activate" ]; then
    source .venv/bin/activate
fi

mkdir -p logs

get_pid_by_port_or_pattern() {
    local port="$1"
    local pattern="$2"
    local pid=""
    if command -v lsof &>/dev/null; then
        pid=$(lsof -t -i:"$port" 2>/dev/null | head -n 1)
    fi
    if [ -z "$pid" ] && command -v pgrep &>/dev/null; then
        pid=$(pgrep -f "$pattern" 2>/dev/null | head -n 1)
    fi
    echo "$pid"
}

echo "========================================================"
echo "   Starting Antigravity Bridge, Music & Telegram Bot"
echo "========================================================"

# 1. Start AGY OpenAI Bridge
BRIDGE_PID=$(get_pid_by_port_or_pattern 8001 "openai_agy_bridge.py")
if [ -n "$BRIDGE_PID" ]; then
    echo "[INFO] AGY Bridge Server is ALREADY running (PID: $BRIDGE_PID)."
else
    echo "[STARTING] Launching AGY Bridge Server on port 8001..."
    nohup "$PY" openai_agy_bridge.py > logs/bridge.log 2>&1 &
fi

# 2. Start PC Music Player
MUSIC_PID=$(get_pid_by_port_or_pattern 8002 "music_player_server.js")
if [ -n "$MUSIC_PID" ]; then
    echo "[INFO] Music Player Server is ALREADY running (PID: $MUSIC_PID)."
else
    if command -v node &>/dev/null && [ -f "music_player_server.js" ]; then
        echo "[STARTING] Launching PC Music Player Server on port 8002..."
        nohup node music_player_server.js > logs/music.log 2>&1 &
    fi
fi

# 3. Start Telegram Bot
BOT_PID=$(pgrep -f "telegram_bot.py" 2>/dev/null | head -n 1)
if [ -n "$BOT_PID" ]; then
    echo "[INFO] Telegram Bot is ALREADY running (PID: $BOT_PID)."
else
    echo "[STARTING] Launching Telegram Bot..."
    nohup "$PY" telegram_bot.py > logs/bot.log 2>&1 &
fi

echo "========================================================"
echo "   Services started in background!"
echo "   - Bridge Log : logs/bridge.log"
echo "   - Music Log  : logs/music.log"
echo "   - Bot Log    : logs/bot.log"
echo "========================================================"
