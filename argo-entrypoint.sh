#!/bin/sh
# Argo 隧道启动脚本，支持临时隧道和固定隧道
set -e

# 安装 cloudflared
ARCH=$(uname -m)
case "$ARCH" in
    x86_64|amd64) ARCH="amd64" ;;
    aarch64|arm64) ARCH="arm64" ;;
esac
wget -qO /usr/local/bin/cloudflared "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${ARCH}"
chmod +x /usr/local/bin/cloudflared

ARGO_AUTH=${ARGO_AUTH:-}
ARGO_DOMAIN=${ARGO_DOMAIN:-}
VMESS_PORT=${VMESS_PORT:-8001}

if [ -n "$ARGO_AUTH" ]; then
    if echo "$ARGO_AUTH" | grep -q "TunnelSecret"; then
        echo "$ARGO_AUTH" > /etc/sing-box/tunnel.json
        TUNNEL_ID=$(printf '%s' "$ARGO_AUTH" | sed -n 's/.*"TunnelID"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
        [ -n "$TUNNEL_ID" ] || {
            echo "ARGO_AUTH JSON must contain a TunnelID" >&2
            exit 1
        }
        cat > /etc/sing-box/tunnel.yml << EOF
tunnel: $TUNNEL_ID
credentials-file: /etc/sing-box/tunnel.json
protocol: http2

ingress:
  - hostname: $ARGO_DOMAIN
    service: http://sing-box:$VMESS_PORT
    originRequest:
      noTLSVerify: true
  - service: http_status:404
EOF
        exec cloudflared tunnel --edge-ip-version auto --config /etc/sing-box/tunnel.yml run
    else
        exec cloudflared tunnel --edge-ip-version auto --no-autoupdate --protocol http2 run --token "$ARGO_AUTH"
    fi
else
    # 临时隧道 - 日志写入文件供 gen-sub 读取域名
    cloudflared tunnel --url http://sing-box:$VMESS_PORT --no-autoupdate --edge-ip-version auto --protocol http2 2>&1 | tee /etc/sing-box/argo.log
fi
