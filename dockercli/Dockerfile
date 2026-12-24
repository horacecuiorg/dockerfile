FROM debian:bookworm-slim
LABEL version="20261224-v1.0.3"

# 安装基础工具
RUN apt-get update && apt-get install -y \
    curl \
    gnupg \
    ca-certificates \
    lsb-release \
    uidmap \
    sudo \
    bash \
    && rm -rf /var/lib/apt/lists/*

# 安装 Docker CLI 和 Compose 插件
RUN curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/debian \
    $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker.list && \
    apt-get update && apt-get install -y \
    docker-ce-cli \
    docker-compose-plugin \
    && rm -rf /var/lib/apt/lists/*

# 预置默认用户并赋予免密 sudo（关键）
RUN groupadd -g 1000 dockeruser && \
    useradd -m -u 1000 -g 1000 -s /bin/bash dockeruser && \
    usermod -aG sudo dockeruser && \
    echo "dockeruser ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/dockeruser && \
    chmod 0440 /etc/sudoers.d/dockeruser

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENV UID=1000 \
    GID=1000 \
    USERNAME=dockeruser \
    GROUPNAME=dockeruser \
    DOCKER_GID=999

# 切换默认用户：docker exec 进来默认就是 dockeruser
USER dockeruser

ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash"]