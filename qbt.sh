#!/bin/bash
set -e

# Проверка прав суперпользователя
if [ "$EUID" -ne 0 ]; then
    echo "Пожалуйста, запустите скрипт с sudo: sudo ./install_qbittorrent.sh"
    exit 1
fi

# Каталог загрузок (указан пользователем)
DOWNLOAD_DIR="/home/beyson/obmen/downloads"

echo "=== Установка qBittorrent-nox из стабильного PPA ==="
add-apt-repository ppa:qbittorrent-team/qbittorrent-stable -y
apt update
apt install qbittorrent-nox -y

echo "=== Создание служебного пользователя qbittorrent ==="
if ! id "qbittorrent" &>/dev/null; then
    adduser --system --group --no-create-home qbittorrent
    echo "Пользователь qbittorrent создан."
else
    echo "Пользователь qbittorrent уже существует."
fi

echo "=== Создание каталога для конфигурации ==="
mkdir -p /var/lib/qbittorrent/config
chown -R qbittorrent:qbittorrent /var/lib/qbittorrent
chmod 755 /var/lib/qbittorrent

echo "=== Создание каталога загрузок: $DOWNLOAD_DIR ==="
mkdir -p "$DOWNLOAD_DIR"
chmod 777 "$DOWNLOAD_DIR"   # Права 777, как запрошено

# Добавляем пользователя qbittorrent в группу пользователя beyson (если существует)
if id "beyson" &>/dev/null; then
    GROUP=$(id -gn beyson)
    usermod -a -G "$GROUP" qbittorrent
    # Права на каталог уже 777, поэтому дополнительно не меняем
    echo "Пользователь qbittorrent добавлен в группу $GROUP."
else
    echo "Пользователь beyson не найден, права на каталог уже выставлены 777."
fi

echo "=== Предварительная настройка qBittorrent (путь загрузок) ==="
# Создаём/дописываем конфиг, чтобы при первом запуске уже был нужный путь
cat >> /var/lib/qbittorrent/config/qBittorrent.conf <<EOF
[Preferences]
Downloads\SavePath=$DOWNLOAD_DIR
EOF
chown qbittorrent:qbittorrent /var/lib/qbittorrent/config/qBittorrent.conf

echo "=== Создание systemd-сервиса ==="
cat > /etc/systemd/system/qbittorrent-nox.service <<EOF
[Unit]
Description=qBittorrent-nox
After=network.target

[Service]
Type=forking
User=qbittorrent
Group=qbittorrent
ExecStart=/usr/bin/qbittorrent-nox -d --webui-port=8080 --profile=/var/lib/qbittorrent/config
Restart=on-failure
RestartSec=5
PrivateTmp=true
NoNewPrivileges=true

[Install]
WantedBy=multi-user.target
EOF

echo "=== Активация и запуск сервиса ==="
systemctl daemon-reload
systemctl enable qbittorrent-nox
systemctl start qbittorrent-nox

echo "=== Проверка статуса ==="
systemctl status qbittorrent-nox --no-pager

echo ""
echo "✅ Установка завершена успешно!"
echo "➡️ Веб-интерфейс доступен по адресу: http://<IP-сервера>:8080"
echo "🔑 Логин/пароль по умолчанию: admin / adminadmin (рекомендуется сменить)"
echo "📁 Каталог загрузок: $DOWNLOAD_DIR (права 777)"
echo "⚙️ Настройки хранятся в /var/lib/qbittorrent/config"
echo "📄 Путь загрузок уже прописан в конфиге, но при желании его можно изменить в веб-интерфейсе."