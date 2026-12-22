#!/bin/sh

COUNT_FILE="/tmp/ddns_run_count"
BOOT_ID_FILE="/tmp/ddns_boot_id"

# 用 PID 1 (supercronic) 的启动时间作为本次容器运行的唯一标识
# 只要容器 restart、重建或宿主机重启，这个值就会变化，计数器自动清零
CURRENT_BOOT_ID="$(awk '{print $22}' /proc/1/stat 2>/dev/null || echo 'unknown')"
LAST_BOOT_ID="$(cat "$BOOT_ID_FILE" 2>/dev/null || echo '')"

if [ "$CURRENT_BOOT_ID" != "$LAST_BOOT_ID" ]; then
    RUN_COUNT=1
    echo "$CURRENT_BOOT_ID" > "$BOOT_ID_FILE"
else
    RUN_COUNT=$(( $(cat "$COUNT_FILE" 2>/dev/null || echo 0) + 1 ))
fi
echo "$RUN_COUNT" > "$COUNT_FILE"

if [ -z "$DNS_UPDATE_URL" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [第 ${RUN_COUNT} 次] 错误: 未设置环境变量 DNS_UPDATE_URL，退出执行。"
    exit 1
fi

echo "[$(date '+%Y-%m-%d %H:%M:%S')] [第 ${RUN_COUNT} 次] 开始获取 IP 地址..."

IPV6_ADDR=$(curl -6 -s --connect-timeout 5 --max-time 10 ip.sb | awk -F: '{print $1":"$2":"$3":"$4}')
#IPV4_ADDR=$(curl -4 -s --connect-timeout 5 --max-time 10 ip.sb)

if [ -n "$IPV6_ADDR" ] && [ "$IPV6_ADDR" != ":::" ]; then
    echo "成功获取到 IPv6 地址的前四段: ${IPV6_ADDR}"
    MY_IPV6_ADDR="$IPV6_ADDR"
else
    echo "未能获取到 IPv6 地址，使用默认值。"
    MY_IPV6_ADDR="1111:1111:1111:1111"
fi

#echo "当前 IPv4 地址: ${IPV4_ADDR:-未获取到}"
echo "开始更新 DNS 服务，使用的 IPv6 前缀是: ${MY_IPV6_ADDR}"

TARGET_URL="${DNS_UPDATE_URL%/}/?pre=${MY_IPV6_ADDR}"
curl -4 --http1.1 -L -sS --connect-timeout 10 --max-time 25 \
  -w "\nHTTP状态码: %{http_code}, 耗时: %{time_total}s\n" \
  -X POST "$TARGET_URL"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] [第 ${RUN_COUNT} 次] DNS 更新请求完成。"