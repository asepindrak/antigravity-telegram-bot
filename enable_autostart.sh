#!/bin/bash
# Enable Auto-Start on Linux (systemd user service / cron fallback) or macOS (LaunchAgent)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OS="$(uname -s)"

# Build a reliable PATH for background/boot execution
SERVICE_PATH="$HOME/.gemini/antigravity-cli/bin:$HOME/.local/bin"
if [ -d "$SCRIPT_DIR/.venv/bin" ]; then
    SERVICE_PATH="$SCRIPT_DIR/.venv/bin:$SERVICE_PATH"
fi
if command -v node &>/dev/null; then
    NODE_DIR="$(dirname "$(command -v node)")"
    case ":$SERVICE_PATH:" in
        *":$NODE_DIR:"*) ;;
        *) SERVICE_PATH="$SERVICE_PATH:$NODE_DIR" ;;
    esac
fi
if [ "$OS" = "Darwin" ]; then
    SERVICE_PATH="$SERVICE_PATH:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
else
    SERVICE_PATH="$SERVICE_PATH:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
fi

echo "========================================================"
echo "   Configuring Auto-Start at Boot for $OS"
echo "========================================================"

if [ "$OS" = "Linux" ]; then
    if command -v systemctl &>/dev/null && systemctl --user show-environment &>/dev/null; then
        SYSTEMD_DIR="$HOME/.config/systemd/user"
        mkdir -p "$SYSTEMD_DIR"
        SERVICE_FILE="$SYSTEMD_DIR/antigravity-telegram-bot.service"

        cat <<EOF > "$SERVICE_FILE"
[Unit]
Description=Antigravity OpenAI Bridge and Telegram Bot
After=network-online.target
Wants=network-online.target

[Service]
Type=forking
WorkingDirectory=$SCRIPT_DIR
Environment="PATH=$SERVICE_PATH"
ExecStart=$SCRIPT_DIR/start_services.sh
ExecStop=$SCRIPT_DIR/stop_services.sh
Restart=on-failure
RestartSec=10

[Install]
WantedBy=default.target
EOF

        systemctl --user daemon-reload
        systemctl --user enable antigravity-telegram-bot.service
        echo "✓ Linux systemd user service installed and enabled:"
        echo "  $SERVICE_FILE"

        # Enable lingering so systemd --user runs at boot without requiring an active login
        if command -v loginctl &>/dev/null; then
            loginctl enable-linger "$USER" 2>/dev/null || sudo -n loginctl enable-linger "$USER" 2>/dev/null || true
            LINGER_STATE=$(loginctl show-user "$USER" -p Linger 2>/dev/null | cut -d= -f2)
            if [ "$LINGER_STATE" = "yes" ]; then
                echo "✓ User lingering enabled (auto-starts at boot even without login)"
            else
                echo "⚠️ Could not enable user lingering automatically."
                echo "   To start at boot before login, run: sudo loginctl enable-linger $USER"
            fi
        fi
        echo "  Control with: systemctl --user [start|stop|restart|status] antigravity-telegram-bot"
    elif command -v crontab &>/dev/null; then
        mkdir -p "$SCRIPT_DIR/logs"
        CRON_LINE="@reboot /bin/bash \"$SCRIPT_DIR/start_services.sh\" >> \"$SCRIPT_DIR/logs/autostart.log\" 2>&1"
        (crontab -l 2>/dev/null | grep -v "antigravity-telegram-bot" | grep -v "$SCRIPT_DIR/start_services.sh"; echo "$CRON_LINE") | crontab -
        echo "✓ Systemd user session unavailable; configured @reboot crontab auto-start."
    else
        echo "⚠️ Neither systemd user session nor crontab is available for auto-start."
        exit 1
    fi

elif [ "$OS" = "Darwin" ]; then
    LAUNCH_DIR="$HOME/Library/LaunchAgents"
    mkdir -p "$LAUNCH_DIR" "$SCRIPT_DIR/logs"
    PLIST_FILE="$LAUNCH_DIR/com.antigravity.telegrambot.plist"

    cat <<EOF > "$PLIST_FILE"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.antigravity.telegrambot</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$SCRIPT_DIR/start_services.sh</string>
    </array>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>$SERVICE_PATH</string>
    </dict>
    <key>RunAtLoad</key>
    <true/>
    <key>WorkingDirectory</key>
    <string>$SCRIPT_DIR</string>
    <key>StandardOutPath</key>
    <string>$SCRIPT_DIR/logs/launchd.log</string>
    <key>StandardErrorPath</key>
    <string>$SCRIPT_DIR/logs/launchd.log</string>
</dict>
</plist>
EOF

    launchctl bootout "gui/$(id -u)" "$PLIST_FILE" 2>/dev/null || launchctl unload "$PLIST_FILE" 2>/dev/null || true
    launchctl bootstrap "gui/$(id -u)" "$PLIST_FILE" 2>/dev/null || launchctl load -w "$PLIST_FILE" 2>/dev/null || true
    echo "✓ macOS LaunchAgent installed and loaded:"
    echo "  $PLIST_FILE"
fi

echo "========================================================"
