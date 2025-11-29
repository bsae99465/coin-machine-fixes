#!/bin/bash

# ==========================================
# Coin Machine Setup (V7: Wrapper Fix)
# Author: Boss (Bosshub)
# System: Raspberry Pi 5
# Update: Use wrapper script for stable display
# ==========================================

echo -e "\033[1;36m"
echo "   ___               _   _       _      "
echo "  / __\ ___  ___ ___| |_| |_   _| |__   "
echo " /__\/// _ \/ __/ __/  __ | | | | '_ \  "
echo "/ \/  \ (_) \__ \__ \ | | | |_| | |_) | "
echo "\_____/\___/|___/___/_| |_|\__,_|_.__/  "
echo -e "\033[0m"
echo "----------------------------------------"
echo "   Coin Machine Installer - V7 (Final)"
echo "----------------------------------------"
sleep 2

set -e
TARGET_USER="pi5"
USER_HOME="/home/${TARGET_USER}"
APP_DIR="${USER_HOME}/Desktop/application"
WRAPPER_SCRIPT="${APP_DIR}/start_kiosk.sh"
SERVICE_API="/etc/systemd/system/coin_api.service"
SERVICE_GUI="/etc/systemd/system/coin_gui.service"

if [ "$EUID" -ne 0 ]; then
  echo "❌ Error: Please run as root (sudo)."
  exit 1
fi

echo "🚀 Starting Installation (V7)..."

# 1. Cleanup
echo "🧹 Cleaning up..."
systemctl stop coin_api.service 2>/dev/null || true
systemctl stop coin_gui.service 2>/dev/null || true
pkill -f "python3" || true

# 2. Create Wrapper Script (หัวใจสำคัญของ V7)
# สคริปต์นี้จะบังคับค่าจอภาพให้ชัวร์ที่สุดก่อนรันแอป
echo "⚙️  Creating Wrapper Script..."
cat > "${WRAPPER_SCRIPT}" <<EOF
#!/bin/bash
# Force Display Environment for Pi 5
export DISPLAY=:0
export WAYLAND_DISPLAY=wayland-1
export XDG_RUNTIME_DIR=/run/user/1000
export XAUTHORITY=${USER_HOME}/.Xauthority

# Driver Settings
export SDL_VIDEODRIVER=x11
export KIVY_GL_BACKEND=gl
export KIVY_WINDOW=sdl2

# Wait for Desktop
sleep 10

# Run App
cd ${APP_DIR}
/usr/bin/python3 ${APP_DIR}/app.py
EOF

# Set Permission
chmod +x "${WRAPPER_SCRIPT}"
chown ${TARGET_USER}:${TARGET_USER} "${WRAPPER_SCRIPT}"

# 3. Setup API Service
echo "⚙️  Configuring API Service..."
cat > "${SERVICE_API}" <<EOF
[Unit]
Description=Coin Machine API
After=network.target
StartLimitIntervalSec=0

[Service]
User=${TARGET_USER}
WorkingDirectory=${APP_DIR}
ExecStart=/usr/bin/python3 ${APP_DIR}/api.py
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal
SyslogIdentifier=coin_api

[Install]
WantedBy=multi-user.target
EOF

# 4. Setup GUI Service (Calling Wrapper)
echo "⚙️  Configuring GUI Service..."
cat > "${SERVICE_GUI}" <<EOF
[Unit]
Description=Coin Machine GUI Kiosk
After=graphical.target
StartLimitIntervalSec=0

[Service]
User=${TARGET_USER}
WorkingDirectory=${APP_DIR}
# เรียก Wrapper Script แทนการเรียก Python ตรงๆ
ExecStart=${WRAPPER_SCRIPT}
Restart=always
RestartSec=3
StandardOutput=journal
StandardError=journal
SyslogIdentifier=coin_gui

[Install]
WantedBy=graphical.target
EOF

# 5. Activation
echo "🔄 Reloading Systemd..."
systemctl daemon-reload

echo "▶️  Starting Services..."
systemctl enable coin_api.service
systemctl restart coin_api.service
systemctl enable coin_gui.service
systemctl restart coin_gui.service

echo ""
echo "🎉 Setup V7 Complete! Wrapper script installed."
echo "   Wait 10 seconds for the app to appear."
