FROM alpine:3.20
LABEL version="20261222-v1.0.3"
RUN apk add --no-cache curl tzdata

ARG TARGETARCH
ENV SUPERCRONIC_VERSION=v0.2.52

# 下载对应架构的 Supercronic
RUN case "${TARGETARCH}" in \
      amd64|arm64) SUPERCRONIC="supercronic-linux-${TARGETARCH}" ;; \
      *) echo "Unsupported arch: ${TARGETARCH}" && exit 1 ;; \
    esac \
 && curl -fsSLO "https://github.com/aptible/supercronic/releases/download/${SUPERCRONIC_VERSION}/${SUPERCRONIC}" \
 && chmod +x "$SUPERCRONIC" \
 && mv "$SUPERCRONIC" "/usr/local/bin/${SUPERCRONIC}" \
 && ln -s "/usr/local/bin/${SUPERCRONIC}" /usr/local/bin/supercronic

# 创建一个无特权的系统用户组和用户（固定 UID/GID 1000，方便统一管理）
RUN addgroup -g 1000 -S appgroup \
 && adduser -u 1000 -S appuser -G appgroup

WORKDIR /app

# 复制文件并直接将所有权赋给普通用户 appuser
COPY --chown=appuser:appgroup update_dns.sh crontab ./
RUN chmod +x /app/update_dns.sh

# 切换到普通用户身份运行容器
USER appuser

CMD ["/usr/local/bin/supercronic", "/app/crontab"]