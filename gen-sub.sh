#!/bin/sh
# Generate node links and nginx configuration after the Argo container starts.
set -eu

CONFIG_DIR="/etc/sing-box"
read_param() {
    sed -n "s/^$1=//p" "$CONFIG_DIR/params.env" | sed -n '1p'
}

UUID=$(read_param UUID)
PASSWORD=$(read_param PASSWORD)
PUBLIC_KEY=$(read_param PUBLIC_KEY)
FINGERPRINT=$(read_param FINGERPRINT)
VLESS_PORT=$(read_param VLESS_PORT)
VMESS_PORT=$(read_param VMESS_PORT)
HY2_PORT=$(read_param HY2_PORT)
TUIC_PORT=$(read_param TUIC_PORT)
NGINX_PORT=$(read_param NGINX_PORT)
CFIP=$(read_param CFIP)
CFPORT=$(read_param CFPORT)
ENABLE_SOCKS5=$(read_param ENABLE_SOCKS5)
SOCKS5_PORT=$(read_param SOCKS5_PORT)
SOCKS5_USERNAME=$(read_param SOCKS5_USERNAME)
SOCKS5_PASSWORD=$(read_param SOCKS5_PASSWORD)
ENABLE_ANYTLS=$(read_param ENABLE_ANYTLS)
ANYTLS_PORT=$(read_param ANYTLS_PORT)
ENABLE_SS2022=$(read_param ENABLE_SS2022)
SS2022_PORT=$(read_param SS2022_PORT)
SS2022_METHOD=$(read_param SS2022_METHOD)
SS2022_PASSWORD=$(read_param SS2022_PASSWORD)

server_ip=$(wget -qO- -T 3 http://ip.sb 2>/dev/null || true)
[ -n "$server_ip" ] || server_ip=$(wget -qO- -T 3 http://ipv6.ip.sb 2>/dev/null || true)
case "$server_ip" in
    *:*)
        case "$server_ip" in
            \[*\]) ;;
            *) server_ip="[$server_ip]" ;;
        esac
        ;;
esac
[ -n "$server_ip" ] || server_ip="YOUR_SERVER_IP"

NODE_NAME=${NODE_NAME:-}
if [ -z "$NODE_NAME" ]; then
    NODE_NAME=$(wget -qO- -T 3 "https://api.ip.sb/geoip" 2>/dev/null | \
        sed -n 's/.*"country_code"[[:space:]]*:[[:space:]]*"\([^"]*\)".*"isp"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1-\2/p' | \
        sed 's/ /_/g') || true
    if [ -z "$NODE_NAME" ]; then
        NODE_NAME=$(wget -qO- -T 3 "https://ipapi.co/json" 2>/dev/null | \
            sed -n 's/.*"country_code"[[:space:]]*:[[:space:]]*"\([^"]*\)".*"org"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1-\2/p' | \
            sed 's/ /_/g') || true
    fi
    [ -n "$NODE_NAME" ] || NODE_NAME="vps"
fi

if [ -z "${ARGO_DOMAIN:-}" ]; then
    i=0
    while [ "$i" -lt 15 ]; do
        if [ -f "$CONFIG_DIR/argo.log" ]; then
            ARGO_DOMAIN=$(sed -n 's|.*https://\([^/]*trycloudflare\.com\).*|\1|p' "$CONFIG_DIR/argo.log")
        fi
        [ -n "${ARGO_DOMAIN:-}" ] && break
        i=$((i + 1))
        sleep 2
    done
fi
ARGO_DOMAIN=${ARGO_DOMAIN:-ARGO_DOMAIN_NOT_READY}

VMESS="{\"v\":\"2\",\"ps\":\"${NODE_NAME}\",\"add\":\"${CFIP}\",\"port\":\"${CFPORT}\",\"id\":\"${UUID}\",\"aid\":\"0\",\"scy\":\"auto\",\"net\":\"ws\",\"type\":\"none\",\"host\":\"${ARGO_DOMAIN}\",\"path\":\"/vmess-argo?ed=2560\",\"tls\":\"tls\",\"sni\":\"${ARGO_DOMAIN}\",\"alpn\":\"\",\"fp\":\"firefox\",\"allowInsecure\":\"false\"}"
VMESS_B64=$(printf '%s' "$VMESS" | base64 | tr -d '\n')

cat > "$CONFIG_DIR/url.txt" << EOF
vless://${UUID}@${server_ip}:${VLESS_PORT}?encryption=none&flow=xtls-rprx-vision&security=reality&sni=www.iij.ad.jp&fp=firefox&pbk=${PUBLIC_KEY}&type=tcp&headerType=none#${NODE_NAME}

vmess://${VMESS_B64}

hysteria2://${UUID}@${server_ip}:${HY2_PORT}/?sni=www.bing.com&insecure=1&pinSHA256=${FINGERPRINT}&alpn=h3&obfs=none#${NODE_NAME}

tuic://${UUID}:${UUID}@${server_ip}:${TUIC_PORT}?sni=www.bing.com&congestion_control=bbr&udp_relay_mode=native&alpn=h3&allow_insecure=1#${NODE_NAME}
EOF

if [ "$ENABLE_SOCKS5" = true ]; then
    socks_auth=$(printf '%s' "${SOCKS5_USERNAME}:${SOCKS5_PASSWORD}" | base64 | tr -d '\n')
    printf '\nsocks://%s@%s:%s#%s\n' "$socks_auth" "$server_ip" "$SOCKS5_PORT" "$NODE_NAME" >> "$CONFIG_DIR/url.txt"
fi

if [ "$ENABLE_ANYTLS" = true ]; then
    printf '\nanytls://%s@%s:%s?insecure=1&sni=bing.com#%s\n' \
        "$UUID" "$server_ip" "$ANYTLS_PORT" "$NODE_NAME" >> "$CONFIG_DIR/url.txt"
fi

if [ "$ENABLE_SS2022" = true ]; then
    ss_auth=$(printf '%s:%s' "$SS2022_METHOD" "$SS2022_PASSWORD" | base64 | tr -d '\n')
    printf '\nss://%s@%s:%s#%s\n' "$ss_auth" "$server_ip" "$SS2022_PORT" "$NODE_NAME" >> "$CONFIG_DIR/url.txt"
fi

base64 "$CONFIG_DIR/url.txt" | tr -d '\n' > "$CONFIG_DIR/sub.txt"

sed "s/\${NGINX_PORT}/$NGINX_PORT/g; s/\${PASSWORD}/$PASSWORD/g" \
    "$CONFIG_DIR/nginx.conf.template" > "$CONFIG_DIR/nginx-sub.conf"

mkdir -p "$CONFIG_DIR/output"
cp "$CONFIG_DIR/url.txt" "$CONFIG_DIR/output/url.txt"
cp "$CONFIG_DIR/sub.txt" "$CONFIG_DIR/output/sub.txt"

echo "===== 节点信息 ====="
cat "$CONFIG_DIR/url.txt"
echo ""
echo "===== 订阅链接 ====="
echo "通用订阅: http://${server_ip}:${NGINX_PORT}/${PASSWORD}"
echo "Clash: https://sublink.eooce.com/clash?config=http://${server_ip}:${NGINX_PORT}/${PASSWORD}"
echo "Sing-box: https://sublink.eooce.com/singbox?config=http://${server_ip}:${NGINX_PORT}/${PASSWORD}"
echo "Surge: https://sublink.eooce.com/surge?config=http://${server_ip}:${NGINX_PORT}/${PASSWORD}"
echo "===================="

cp "$CONFIG_DIR/nginx-sub.conf" /etc/nginx/conf.d/default.conf
exec nginx -g 'daemon off;'
