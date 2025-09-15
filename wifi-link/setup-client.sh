#!/bin/bash
set -e

echo "=== Git Credentials ==="
read -p "Install for User (current user):" NORMAL_USER
read -p "GitHub Username: " GITHUB_USERNAME
read -s -p "GitHub Personal Access Token: " GITHUB_PASSWORD
echo

USER_HOME="/home/$NORMAL_USER"

echo "=== Install system dependencies ==="
apt-get update
apt-get install -y git curl

echo "=== Clone wifi-link-client repo ==="
if [ ! -d "$USER_HOME/wifi-link-client" ]; then
    sudo -u "$NORMAL_USER" git clone https://$GITHUB_USERNAME:$GITHUB_PASSWORD@github.com/DailyLollipops/wifi-link-client.git "$USER_HOME/wifi-link-client"
fi
echo "Repository cloned"

echo "=== Install uv for user $NORMAL_USER ==="
sudo -u "$NORMAL_USER" bash -c "
curl -LsSf https://astral.sh/uv/install.sh | bash
echo 'export PATH=$USER_HOME/.local/bin:\$PATH' >> $USER_HOME/.bashrc
"
export PATH="$USER_HOME/.local/bin:$PATH"
echo "uv installed for user $NORMAL_USER"

echo "=== Install Python 3.12 via uv ==="
sudo -u "$NORMAL_USER" bash -c "
export PATH=$USER_HOME/.local/bin:\$PATH
uv python install 3.12
"
echo "Python 3.12 installed"

echo "=== Install WiFi client ==="
sudo -u "$NORMAL_USER" bash -c "
export PATH=$USER_HOME/.local/bin:\$PATH
cd $USER_HOME/wifi-link-client
uv tool install . --python 3.12
"
cd $USER_HOME
rm -rf wifi-link-client

echo "=== Setup WiFi client as systemd service ==="
SERVICE_PATH="/etc/systemd/system/wifi-link-client.service"
EXEC_PATH="$USER_HOME/.local/bin/wifi-link-client start"

tee "$SERVICE_PATH" > /dev/null <<EOF
[Unit]
Description=WiFi Link Client
After=network.target

[Service]
ExecStart=$EXEC_PATH
Restart=always
User=$NORMAL_USER
WorkingDirectory=$USER_HOME
Environment=PATH=$USER_HOME/.local/bin:/usr/bin:/bin

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable wifi-link-client

echo "=== Installation complete ==="
echo "Please start a new shell or run 'source ~/.bashrc' to use uv as $NORMAL_USER."
echo "Configure with wifi-link-client configure-env and start service with systemctl start wifi-link-client."
echo "Check logs with: journalctl -u wifi-link-client -f"
