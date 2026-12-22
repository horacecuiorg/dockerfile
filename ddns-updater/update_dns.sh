#!/bin/sh

# 检查必填的环境变量
if [ -z "$DNS_UPDATE_URL" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 错误: 未设置环境变量 DNS_UPDATE_URL，退出执行。"
    exit 1
fi

echo "[$(date '+%Y-%m-%d %H:%M:%S')] 开始获取 IP 地址..."

IPV6_ADDR=$(curl -6 -s --max-time 10 ip.sb | awk -F: '{print $1":"$2":"$3":"$4}')
IPV4_ADDR=$(curl -4 -s --max-time 10 ip.sb)

if [ -n "$IPV6_ADDR" ] && [ "$IPV6_ADDR" != ":::" ]; then
    echo "成功获取到 IPv6 地址的前四段: ${IPV6_ADDR}"
    MY_IPV6_ADDR="$IPV6_ADDR"
else
    echo "未能获取到 IPv6 地址，使用默认值。"
    MY_IPV6_ADDR="1111:1111:1111:1111"
fi

echo "当前 IPv4 地址: ${IPV4_ADDR:-未获取到}"
echo "开始更新 DNS 服务，使用的 IPv6 前缀是: ${MY_IPV6_ADDR}"

# 使用环境变量拼接请求（自动兼容末尾带或不带斜杠的情况）
TARGET_URL="${DNS_UPDATE_URL%/}/?pre=${MY_IPV6_ADDR}"
curl -L -sS -X POST "$TARGET_URL"
echo ""
echo "[$(date '+%Y-%m-%d %H:%M:%S')] DNS 更新请求完成。"