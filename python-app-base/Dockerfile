# python-app-base: 服务级 Python 基础镜像
# 供 host-api / temporal-python-worker / newAPIAutoProbe 共用
# 依赖变更时改 requirements.txt 重建本镜像 (push 自动触发 build.yml)
FROM python:3.11-slim
LABEL version="20260801-v1.0.0"

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        curl \
        ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r /tmp/requirements.txt && \
    rm /tmp/requirements.txt
