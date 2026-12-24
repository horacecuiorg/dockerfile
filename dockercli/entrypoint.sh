#!/bin/bash
set -e

# 关键：如果当前不是 root，且拥有免密 sudo，就用 root 身份重新执行本脚本（保留环境变量 -E）
if [ "$(id -u)" -ne 0 ]; then
    exec sudo -E "$0" "$@"
fi

# ===== 以下完全保留你原来的逻辑 =====
USER_ID=${UID:-1000}
GROUP_ID=${GID:-1000}
USERNAME=${USERNAME:-dockeruser}
GROUPNAME=${GROUPNAME:-$USERNAME}
DOCKER_GID=${DOCKER_GID:-999}

# ===== 处理组 =====
EXISTING_GROUP=$(getent group "$GROUP_ID" | cut -d: -f1)
if [ -n "$EXISTING_GROUP" ]; then
    echo "Group with GID $GROUP_ID already exists: $EXISTING_GROUP"
    GROUPNAME=$EXISTING_GROUP
else
    if getent group "$GROUPNAME" >/dev/null; then
        GROUPNAME="${GROUPNAME}_${GROUP_ID}"
    fi
    echo "Creating group $GROUPNAME with GID $GROUP_ID"
    groupadd -g "$GROUP_ID" "$GROUPNAME"
fi

# ===== 处理用户 =====
EXISTING_USER=$(getent passwd "$USER_ID" | cut -d: -f1)
if [ -n "$EXISTING_USER" ]; then
    echo "User with UID $USER_ID already exists: $EXISTING_USER"
    USERNAME=$EXISTING_USER
else
    if id "$USERNAME" >/dev/null 2>&1; then
        USERNAME="${USERNAME}_${USER_ID}"
    fi
    echo "Creating user $USERNAME with UID $USER_ID and GID $GROUP_ID ($GROUPNAME)"
    useradd -m -u "$USER_ID" -g "$GROUP_ID" -s /bin/bash "$USERNAME"
fi

# ===== Docker GID 映射组（自动探测 docker.sock 属组） =====
if [ -S /var/run/docker.sock ]; then
    DOCKER_GID=$(stat -c '%g' /var/run/docker.sock)
    echo "Detected /var/run/docker.sock GID: $DOCKER_GID"
fi

if [ -n "$DOCKER_GID" ]; then
    DOCKER_GROUP_NAME=dockerhost
    if ! getent group "$DOCKER_GID" >/dev/null; then
        groupadd -g "$DOCKER_GID" "$DOCKER_GROUP_NAME"
    else
        DOCKER_GROUP_NAME=$(getent group "$DOCKER_GID" | cut -d: -f1)
    fi
    usermod -aG "$DOCKER_GROUP_NAME" "$USERNAME"
fi

# ===== 添加到 sudo 组 =====
if ! id "$USERNAME" | grep -q '\bsudo\b'; then
    usermod -aG sudo "$USERNAME"
fi

# ===== 设置免密 sudo =====
SUDO_FILE="/etc/sudoers.d/$USERNAME"
LINE="$USERNAME ALL=(ALL) NOPASSWD:ALL"
if [ ! -f "$SUDO_FILE" ] || ! grep -Fxq "$LINE" "$SUDO_FILE"; then
    echo "$LINE" > "$SUDO_FILE"
    chmod 0440 "$SUDO_FILE"
fi

# ===== 切换用户执行 =====
exec sudo -u "$USERNAME" "$@"