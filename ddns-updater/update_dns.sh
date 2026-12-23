#!/bin/sh

COUNT_FILE="/tmp/ddns_run_count"
IPV6_OK_FILE="/tmp/ddns_ipv6_ok_count"
PUSH_OK_FILE="/tmp/ddns_push_ok_count"
BOOT_ID_FILE="/tmp/ddns_boot_id"

# 重试相关环境变量（未设置时使用默认值）
RETRY_INTERVAL="${IPV6_RETRY_INTERVAL:-20}"
MAX_RETRIES="${IPV6_MAX_RETRIES:-3}"

# 用 PID 1 (supercronic) 的启动时间作为本次容器运行的唯一标识
# 只要容器 restart、重建或宿主机重启，这个值就会变化，所有计数器自动清零
CURRENT_BOOT_ID="$(awk '{print $22}' /proc/1/stat 2>/dev/null || echo 'unknown')"
LAST_BOOT_ID="$(cat "$BOOT_ID_FILE" 2>/dev/null || echo '')"

if [ "$CURRENT_BOOT_ID" != "$LAST_BOOT_ID" ]; then
    RUN_COUNT=1
    IPV6_OK_COUNT=0
    PUSH_OK_COUNT=0
    echo "$CURRENT_BOOT_ID" > "$BOOT_ID_FILE"
    echo "$IPV6_OK_COUNT" > "$IPV6_OK_FILE"
    echo "$PUSH_OK_COUNT" > "$PUSH_OK_FILE"
else
    RUN_COUNT=$(( $(cat "$COUNT_FILE" 2>/dev/null || echo 0) + 1 ))
    IPV6_OK_COUNT=$(cat "$IPV6_OK_FILE" 2>/dev/null || echo 0)
    PUSH_OK_COUNT=$(cat "$PUSH_OK_FILE" 2>/dev/null || echo 0)
fi
echo "$RUN_COUNT" > "$COUNT_FILE"

if [ -z "$DNS_UPDATE_URL" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [第 ${RUN_COUNT} 次] 错误: 未设置环境变量 DNS_UPDATE_URL，退出执行。"
    exit 1
fi

echo "[$(date '+%Y-%m-%d %H:%M:%S')] [第 ${RUN_COUNT} 次] 开始获取 IP 地址... (最大重试: ${MAX_RETRIES} 次, 间隔: ${RETRY_INTERVAL}s)"

MY_IPV6_ADDR=""
ATTEMPT=1

while [ "$ATTEMPT" -le "$MAX_RETRIES" ]; do
    IPV6_ADDR=$(curl -6 -s --connect-timeout 5 --max-time 10 ip.sb | awk -F: '{print $1":"$2":"$3":"$4}')

    if [ -n "$IPV6_ADDR" ] && [ "$IPV6_ADDR" != ":::" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] 第 ${ATTEMPT} 次尝试成功获取到 IPv6 地址的前四段: ${IPV6_ADDR}"
        MY_IPV6_ADDR="$IPV6_ADDR"
        IPV6_OK_COUNT=$((IPV6_OK_COUNT + 1))
        echo "$IPV6_OK_COUNT" > "$IPV6_OK_FILE"
        break
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] 第 ${ATTEMPT} 次尝试未能获取到 IPv6 地址。"
        if [ "$ATTEMPT" -lt "$MAX_RETRIES" ]; then
            echo "等待 ${RETRY_INTERVAL} 秒后重试..."
            sleep "$RETRY_INTERVAL"
        fi
    fi
    ATTEMPT=$((ATTEMPT + 1))
done

if [ -z "$MY_IPV6_ADDR" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 连续 ${MAX_RETRIES} 次均未能获取到 IPv6 地址，使用默认值。"
    MY_IPV6_ADDR="1111:1111:1111:1111"
fi

#IPV4_ADDR=$(curl -4 -s --connect-timeout 5 --max-time 10 ip.sb)
#echo "当前 IPv4 地址: ${IPV4_ADDR:-未获取到}"
echo "开始更新 DNS 服务，使用的 IPv6 前缀是: ${MY_IPV6_ADDR}"

TARGET_URL="${DNS_UPDATE_URL%/}/?pre=${MY_IPV6_ADDR}"
CURL_OUT=$(curl -4 --http1.1 -L -sS --connect-timeout 10 --max-time 25 \
  -w "\n__HTTP_CODE__:%{http_code}\nHTTP状态码: %{http_code}, 耗时: %{time_total}s" \
  -X POST "$TARGET_URL")

HTTP_CODE=$(printf '%s\n' "$CURL_OUT" | sed -n 's/^__HTTP_CODE__:\([0-9]*\)$/\1/p' | tail -n 1)
printf '%s\n' "$CURL_OUT" | grep -v '^__HTTP_CODE__:'

if [ -n "$HTTP_CODE" ] && [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 300 ]; then
    PUSH_OK_COUNT=$((PUSH_OK_COUNT + 1))
    echo "$PUSH_OK_COUNT" > "$PUSH_OK_FILE"
fi

echo "[$(date '+%Y-%m-%d %H:%M:%S')] [第 ${RUN_COUNT} 次] DNS 更新请求完成。统计 -> 获取IPv6: ${IPV6_OK_COUNT}/${RUN_COUNT} | 推送成功: ${PUSH_OK_COUNT}/${RUN_COUNT}"