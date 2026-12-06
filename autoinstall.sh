sudo apt install curl iprange
sudo curl -fsSL -o /usr/local/sbin/update-blacklist.sh \
     https://raw.githubusercontent.com/trick77/nftables-blacklist/master/update-blacklist.sh
sudo chmod +x /usr/local/sbin/update-blacklist.sh

sudo mkdir -p /etc/nftables-blacklist
if [ -f /etc/nftables-blacklist/nftables-blacklist.conf ]; then
echo "Config already exists, skipping download"
else
sudo curl -fsSL -o /etc/nftables-blacklist/nftables-blacklist.conf \
  https://raw.githubusercontent.com/trick77/nftables-blacklist/master/nftables-blacklist.conf
fi

# Run initial update:**
sudo /usr/local/sbin/update-blacklist.sh /etc/nftables-blacklist/nftables-blacklist.conf

# Persistence Across Reboots

cat <<'EOF' > nftables-blacklist.service
[Unit]
Description=nftables IP blacklist
After=network.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/update-blacklist.sh /etc/nftables-blacklist/nftables-blacklist.conf
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
if [ ! -f /etc/systemd/system/nftables-blacklist.service ]; then
    sudo cp nftables-blacklist.service /etc/systemd/system
    sudo systemctl daemon-reload
    sudo systemctl enable --now nftables-blacklist.service
else
    echo "/etc/systemd/system/nftables-blacklist.service exists. diff:"
    diff -u /etc/systemd/system/nftables-blacklist.service .
fi

# Automatic Updates (Systemd Timer)

cat <<'EOF' > nftables-blacklist-update.timer
[Unit]
Description=Update nftables IP blacklist daily

[Timer]
OnCalendar=*-*-* 23:33:00
Persistent=true
RandomizedDelaySec=14400

[Install]
WantedBy=timers.target
EOF

cat <<'EOF' > nftables-blacklist-update.service
[Unit]
Description=Update nftables IP blacklist
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/update-blacklist.sh --cron /etc/nftables-blacklist/nftables-blacklist.conf
EOF

# Enable it:

if [ ! -f /etc/systemd/system/nftables-blacklist-update.service ]; then
    sudo cp nftables-blacklist-update.service /etc/systemd/system
    sudo cp nftables-blacklist-update.timer /etc/systemd/system
    sudo systemctl daemon-reload
    sudo systemctl enable --now nftables-blacklist-update.timer
else
    echo "/etc/systemd/system/nftables-blacklist-update.service exists. diff:"
    diff -u /etc/systemd/system/nftables-blacklist-update.service .
fi


## Check Dropped Packets
# sudo nft list chain inet blacklist input

