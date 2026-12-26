#!/bin/sh
# Generate the sing-box configuration from the container environment.
set -eu

CONFIG_DIR="/etc/sing-box"
mkdir -p "$CONFIG_DIR"

VLESS_PORT=${VLESS_PORT:-21345}
VMESS_PORT=${VMESS_PORT:-${ARGO_PORT:-8001}}
HY2_PORT=${HY2_PORT:-21348}
TUIC_PORT=${TUIC_PORT:-21347}
NGINX_PORT=${NGINX_PORT:-21346}
CFIP=${CFIP:-cdns.doon.eu.org}
CFPORT=${CFPORT:-443}
WARP_RULES=${WARP_RULES:-}
PROXY_RULES=${PROXY_RULES:-}
PROXY_TYPE=${PROXY_TYPE:-}
PROXY_SERVER=${PROXY_SERVER:-}
PROXY_PORT=${PROXY_PORT:-}
PROXY_USERNAME=${PROXY_USERNAME:-}
PROXY_PASSWORD=${PROXY_PASSWORD:-}
PROXY_TAG=${PROXY_TAG:-proxy-out}
PROXY_ALL=${PROXY_ALL:-false}
ENABLE_SOCKS5=${ENABLE_SOCKS5:-true}
SOCKS5_PORT=${SOCKS5_PORT:-21349}
SOCKS5_USERNAME=${SOCKS5_USERNAME:-}
SOCKS5_PASSWORD=${SOCKS5_PASSWORD:-}
ENABLE_ANYTLS=${ENABLE_ANYTLS:-true}
ANYTLS_PORT=${ANYTLS_PORT:-21350}
ENABLE_SS2022=${ENABLE_SS2022:-true}
SS2022_PORT=${SS2022_PORT:-21351}
SS2022_METHOD=${SS2022_METHOD:-}
SS2022_PASSWORD=${SS2022_PASSWORD:-}

read_param() {
    [ -f "$CONFIG_DIR/params.env" ] || return 0
    sed -n "s/^$1=//p" "$CONFIG_DIR/params.env" | sed -n '1p'
}

UUID=$(read_param UUID)
PASSWORD=$(read_param PASSWORD)
PUBLIC_KEY=$(read_param PUBLIC_KEY)
PRIVATE_KEY=$(read_param PRIVATE_KEY)
FINGERPRINT=$(read_param FINGERPRINT)
SAVED_SOCKS5_USERNAME=$(read_param SOCKS5_USERNAME)
SAVED_SOCKS5_PASSWORD=$(read_param SOCKS5_PASSWORD)
SAVED_SS2022_PASSWORD=$(read_param SS2022_PASSWORD)
SAVED_SS2022_METHOD=$(read_param SS2022_METHOD)
SS2022_METHOD=${SS2022_METHOD:-${SAVED_SS2022_METHOD:-2022-blake3-aes-128-gcm}}

if [ -z "$PRIVATE_KEY" ] && [ -f "$CONFIG_DIR/config.json" ]; then
    PRIVATE_KEY=$(awk '
        /"tag": "vless-reality"/ { in_vless=1 }
        /"tag": "vmess-ws"/ { in_vless=0 }
        in_vless && /"private_key"/ {
            sub(/^.*"private_key":[[:space:]]*"/, "")
            sub(/".*$/, "")
            print
            exit
        }
    ' "$CONFIG_DIR/config.json")
fi

[ -n "$UUID" ] || UUID=$(cat /proc/sys/kernel/random/uuid)
[ -n "$PASSWORD" ] || PASSWORD=$(tr -dc 'A-Za-z0-9' < /dev/urandom | head -c 24 || true)

if ! command -v openssl >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
    apk add --no-cache openssl jq >/dev/null
fi

if [ -z "$PRIVATE_KEY" ] || [ -z "$PUBLIC_KEY" ]; then
    output=$(sing-box generate reality-keypair)
    PRIVATE_KEY=$(printf '%s\n' "$output" | awk '/PrivateKey:/ {print $2}')
    PUBLIC_KEY=$(printf '%s\n' "$output" | awk '/PublicKey:/ {print $2}')
fi

if [ ! -f "$CONFIG_DIR/cert.pem" ] || [ ! -f "$CONFIG_DIR/private.key" ]; then
    openssl ecparam -genkey -name prime256v1 -out "$CONFIG_DIR/private.key"
    openssl req -new -x509 -days 3650 -key "$CONFIG_DIR/private.key" \
        -out "$CONFIG_DIR/cert.pem" -subj "/CN=bing.com"
fi

FINGERPRINT=$(openssl x509 -noout -fingerprint -sha256 -in "$CONFIG_DIR/cert.pem" |
    cut -d'=' -f2 | sed 's/:/%3A/g')

normalize_bool() {
    case "$1" in
        1|true|yes|on) printf 'true' ;;
        0|false|no|off) printf 'false' ;;
        *)
            echo "Expected a boolean value, got: $1" >&2
            return 1
            ;;
    esac
}

validate_port() {
    case "$2" in
        ''|*[!0-9]*) echo "$1 must be a port number (1-65535)" >&2; return 1 ;;
    esac
    if [ "$2" -lt 1 ] || [ "$2" -gt 65535 ]; then
        echo "$1 must be a port number (1-65535)" >&2
        return 1
    fi
}

ENABLE_SOCKS5=$(normalize_bool "$ENABLE_SOCKS5")
ENABLE_ANYTLS=$(normalize_bool "$ENABLE_ANYTLS")
ENABLE_SS2022=$(normalize_bool "$ENABLE_SS2022")
PROXY_ALL=$(normalize_bool "$PROXY_ALL")

validate_port VLESS_PORT "$VLESS_PORT"
validate_port VMESS_PORT "$VMESS_PORT"
validate_port HY2_PORT "$HY2_PORT"
validate_port TUIC_PORT "$TUIC_PORT"
validate_port NGINX_PORT "$NGINX_PORT"
validate_port SOCKS5_PORT "$SOCKS5_PORT"
validate_port ANYTLS_PORT "$ANYTLS_PORT"
validate_port SS2022_PORT "$SS2022_PORT"

if [ "$ENABLE_SOCKS5" = true ]; then
    SOCKS5_USERNAME=${SOCKS5_USERNAME:-${SAVED_SOCKS5_USERNAME:-$(printf '%s' "$UUID" | cut -c1-8)}}
    SOCKS5_PASSWORD=${SOCKS5_PASSWORD:-${SAVED_SOCKS5_PASSWORD:-$(printf '%s' "$UUID" | sed 's/.*\(............\)$/\1/')}}
fi

if [ -z "$SS2022_PASSWORD" ]; then
    if [ "$SS2022_METHOD" = "$SAVED_SS2022_METHOD" ]; then
        SS2022_PASSWORD=$SAVED_SS2022_PASSWORD
    else
        SS2022_PASSWORD=""
    fi
fi
case "$SS2022_METHOD" in
    2022-blake3-aes-128-gcm) ss2022_key_bytes=16 ;;
    2022-blake3-aes-256-gcm|2022-blake3-chacha20-poly1305) ss2022_key_bytes=32 ;;
    *)
        echo "Unsupported SS2022_METHOD: $SS2022_METHOD" >&2
        exit 1
        ;;
esac
if [ "$ENABLE_SS2022" = true ] && [ -z "$SS2022_PASSWORD" ]; then
    SS2022_PASSWORD=$(dd if=/dev/urandom bs=1 count="$ss2022_key_bytes" 2>/dev/null | base64 | tr -d '\n')
fi

if [ -n "$PROXY_TYPE" ]; then
    case "$PROXY_TYPE" in
        socks|socks5) PROXY_TYPE=socks ;;
        http) ;;
        *)
            echo "PROXY_TYPE must be socks, socks5, or http" >&2
            exit 1
            ;;
    esac
    [ -n "$PROXY_SERVER" ] && [ -n "$PROXY_PORT" ] || {
        echo "PROXY_SERVER and PROXY_PORT are required when PROXY_TYPE is set" >&2
        exit 1
    }
    validate_port PROXY_PORT "$PROXY_PORT"
    if { [ -n "$PROXY_USERNAME" ] && [ -z "$PROXY_PASSWORD" ]; } ||
       { [ -z "$PROXY_USERNAME" ] && [ -n "$PROXY_PASSWORD" ]; }; then
        echo "Set both PROXY_USERNAME and PROXY_PASSWORD, or leave both empty" >&2
        exit 1
    fi
    case "$PROXY_TAG" in
        ''|*[!A-Za-z0-9._-]*|direct|block|wireguard-out)
            echo "PROXY_TAG must be a non-reserved tag using letters, numbers, '.', '_' or '-'" >&2
            exit 1
            ;;
    esac
elif [ -n "$PROXY_SERVER" ] || [ -n "$PROXY_PORT" ] || [ -n "$PROXY_USERNAME" ] || [ -n "$PROXY_PASSWORD" ] || [ "$PROXY_ALL" = true ] || [ -n "$PROXY_RULES" ]; then
    echo "Set PROXY_TYPE to socks or http to configure a proxy outbound" >&2
    exit 1
fi

if [ "$PROXY_ALL" = true ] && [ -z "$PROXY_TYPE" ]; then
    echo "PROXY_ALL requires a configured PROXY_TYPE" >&2
    exit 1
fi
if [ -n "$PROXY_RULES" ] && [ -z "$PROXY_TYPE" ]; then
    echo "PROXY_RULES requires a configured PROXY_TYPE" >&2
    exit 1
fi
if [ "$PROXY_ALL" = true ] && { [ -n "$WARP_RULES" ] || [ -n "$PROXY_RULES" ]; }; then
    echo "PROXY_ALL cannot be combined with WARP_RULES or PROXY_RULES; clear the rule lists" >&2
    exit 1
fi

extra_inbounds_json='[]'
if [ "$ENABLE_SOCKS5" = true ]; then
    extra_inbound=$(jq -cn \
        --argjson port "$SOCKS5_PORT" --arg user "$SOCKS5_USERNAME" --arg pass "$SOCKS5_PASSWORD" \
        '{type:"socks",tag:"socks5-in",listen:"::",listen_port:$port,users:[{username:$user,password:$pass}]}')
    extra_inbounds_json=$(printf '%s' "$extra_inbounds_json" | jq --argjson inbound "$extra_inbound" '. + [$inbound]')
fi
if [ "$ENABLE_ANYTLS" = true ]; then
    extra_inbound=$(jq -cn \
        --argjson port "$ANYTLS_PORT" --arg pass "$UUID" \
        --arg cert "$CONFIG_DIR/cert.pem" --arg key "$CONFIG_DIR/private.key" \
        '{type:"anytls",tag:"anytls",listen:"::",listen_port:$port,users:[{password:$pass}],tls:{enabled:true,certificate_path:$cert,key_path:$key}}')
    extra_inbounds_json=$(printf '%s' "$extra_inbounds_json" | jq --argjson inbound "$extra_inbound" '. + [$inbound]')
fi
if [ "$ENABLE_SS2022" = true ]; then
    extra_inbound=$(jq -cn \
        --argjson port "$SS2022_PORT" --arg method "$SS2022_METHOD" --arg pass "$SS2022_PASSWORD" \
        '{type:"shadowsocks",tag:"shadowsocks-2022",listen:"::",listen_port:$port,method:$method,password:$pass,multiplex:{enabled:true}}')
    extra_inbounds_json=$(printf '%s' "$extra_inbounds_json" | jq --argjson inbound "$extra_inbound" '. + [$inbound]')
fi

extra_outbounds_json='[]'
if [ -n "$PROXY_TYPE" ]; then
    proxy_outbound=$(jq -cn \
        --arg type "$PROXY_TYPE" --arg tag "$PROXY_TAG" --arg server "$PROXY_SERVER" \
        --argjson port "$PROXY_PORT" --arg username "$PROXY_USERNAME" --arg password "$PROXY_PASSWORD" \
        '{type:$type,tag:$tag,server:$server,server_port:$port} +
         (if $username != "" then {username:$username,password:$password} else {} end)')
    extra_outbounds_json=$(printf '%s' "$extra_outbounds_json" | jq --argjson outbound "$proxy_outbound" '. + [$outbound]')
fi

rule_sets_json=""
route_rules_json=""
used_rule_tags="|"
old_ifs=$IFS
IFS=','
add_route_rule() {
    case "$rule_tag" in
        gemini|claude)
            rule_url="https://main.ssss.nyc.mn/$rule_tag.srs"
            ;;
        openai|tiktok|twitter|google|telegram|youtube|netflix)
            rule_url="https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/sing/geo-lite/geosite/$rule_tag.srs"
            ;;
        *)
            echo "Unsupported routing rule set: $rule_tag" >&2
            return 1
            ;;
    esac
    case "$used_rule_tags" in
        *"|$rule_tag|"*)
            echo "Rule set configured more than once: $rule_tag" >&2
            return 1
            ;;
    esac
    used_rule_tags="${used_rule_tags}${rule_tag}|"
    [ -z "$rule_sets_json" ] || rule_sets_json="$rule_sets_json,"
    rule_sets_json="${rule_sets_json}{\"tag\":\"$rule_tag\",\"type\":\"remote\",\"format\":\"binary\",\"url\":\"$rule_url\",\"download_detour\":\"direct\"}"
    [ -z "$route_rules_json" ] || route_rules_json="$route_rules_json,"
    route_rules_json="${route_rules_json}{\"rule_set\":[\"$rule_tag\"],\"outbound\":\"$rule_outbound\"}"
}

rule_outbound=wireguard-out
for rule_tag in $WARP_RULES; do
    [ -n "$rule_tag" ] || continue
    add_route_rule
done
rule_outbound=$PROXY_TAG
for rule_tag in $PROXY_RULES; do
    [ -n "$rule_tag" ] || continue
    add_route_rule
done
IFS=$old_ifs

cat > "$CONFIG_DIR/params.env" << EOF
UUID=$UUID
PASSWORD=$PASSWORD
PUBLIC_KEY=$PUBLIC_KEY
PRIVATE_KEY=$PRIVATE_KEY
FINGERPRINT=$FINGERPRINT
VLESS_PORT=$VLESS_PORT
VMESS_PORT=$VMESS_PORT
HY2_PORT=$HY2_PORT
TUIC_PORT=$TUIC_PORT
NGINX_PORT=$NGINX_PORT
CFIP=$CFIP
CFPORT=$CFPORT
ENABLE_SOCKS5=$ENABLE_SOCKS5
SOCKS5_PORT=$SOCKS5_PORT
SOCKS5_USERNAME=$SOCKS5_USERNAME
SOCKS5_PASSWORD=$SOCKS5_PASSWORD
ENABLE_ANYTLS=$ENABLE_ANYTLS
ANYTLS_PORT=$ANYTLS_PORT
ENABLE_SS2022=$ENABLE_SS2022
SS2022_PORT=$SS2022_PORT
SS2022_METHOD=$SS2022_METHOD
SS2022_PASSWORD=$SS2022_PASSWORD
EOF

cat > "$CONFIG_DIR/config.json" << CONF
{
  "log": { "disabled": false, "level": "error", "timestamp": true },
  "dns": {
    "strategy": "prefer_ipv4",
    "servers": [{ "tag": "local", "type": "local" }]
  },
  "inbounds": [
    {
      "type": "vless", "tag": "vless-reality",
      "listen": "::", "listen_port": $VLESS_PORT,
      "users": [{ "uuid": "$UUID", "flow": "xtls-rprx-vision" }],
      "tls": {
        "enabled": true, "server_name": "www.iij.ad.jp",
        "reality": {
          "enabled": true,
          "handshake": { "server": "www.iij.ad.jp", "server_port": 443 },
          "private_key": "$PRIVATE_KEY",
          "short_id": [""]
        }
      }
    },
    {
      "type": "vmess", "tag": "vmess-ws",
      "listen": "::", "listen_port": $VMESS_PORT,
      "users": [{ "uuid": "$UUID" }],
      "transport": {
        "type": "ws", "path": "/vmess-argo",
        "early_data_header_name": "Sec-WebSocket-Protocol"
      }
    },
    {
      "type": "hysteria2", "tag": "hysteria2",
      "listen": "::", "listen_port": $HY2_PORT,
      "users": [{ "password": "$UUID" }],
      "ignore_client_bandwidth": false,
      "masquerade": "https://bing.com",
      "tls": {
        "enabled": true, "alpn": ["h3"],
        "min_version": "1.3", "max_version": "1.3",
        "certificate_path": "$CONFIG_DIR/cert.pem",
        "key_path": "$CONFIG_DIR/private.key"
      }
    },
    {
      "type": "tuic", "tag": "tuic",
      "listen": "::", "listen_port": $TUIC_PORT,
      "users": [{ "uuid": "$UUID", "password": "$UUID" }],
      "congestion_control": "bbr",
      "tls": {
        "enabled": true, "alpn": ["h3"],
        "certificate_path": "$CONFIG_DIR/cert.pem",
        "key_path": "$CONFIG_DIR/private.key"
      }
    }
  ],
  "outbounds": [
    { "type": "direct", "tag": "direct" },
    { "type": "block", "tag": "block" }
  ],
  "endpoints": [
    {
      "type": "wireguard", "tag": "wireguard-out",
      "address": ["172.16.0.2/32", "2606:4700:110:8dfe:d141:69bb:6b80:925/128"],
      "private_key": "YFYOAdbw1bKTHlNNi+aEjBM3BO7unuFC5rOkMRAz9XY=",
      "mtu": 1280,
      "peers": [{
        "address": "engage.cloudflareclient.com",
        "port": 2408,
        "public_key": "bmXOC+F1FxEMF9dyiK2H5/1SUtzH0JuVo51h2wPfgyo=",
        "reserved": [78, 135, 76],
        "allowed_ips": ["0.0.0.0/0", "::/0"]
      }]
    }
  ],
  "route": {
    "rule_set": [$rule_sets_json],
    "rules": [$route_rules_json],
    "final": "$([ "$PROXY_ALL" = true ] && printf '%s' "$PROXY_TAG" || printf 'direct')"
  }
}
CONF

jq --argjson inbounds "$extra_inbounds_json" --argjson outbounds "$extra_outbounds_json" \
    '.inbounds += $inbounds | .outbounds += $outbounds' \
    "$CONFIG_DIR/config.json" > "$CONFIG_DIR/config.json.tmp"
mv "$CONFIG_DIR/config.json.tmp" "$CONFIG_DIR/config.json"

if [ -n "${ARGO_AUTH:-}" ] && printf '%s' "$ARGO_AUTH" | grep -q "TunnelSecret"; then
    printf '%s\n' "$ARGO_AUTH" > "$CONFIG_DIR/tunnel.json"
    TUNNEL_ID=$(printf '%s' "$ARGO_AUTH" | sed -n 's/.*"TunnelID"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
    [ -n "$TUNNEL_ID" ] || {
        echo "ARGO_AUTH JSON must contain a TunnelID" >&2
        exit 1
    }
    cat > "$CONFIG_DIR/tunnel.yml" << EOF
tunnel: $TUNNEL_ID
credentials-file: $CONFIG_DIR/tunnel.json
protocol: http2

ingress:
  - hostname: ${ARGO_DOMAIN:-}
    service: http://sing-box:$VMESS_PORT
    originRequest:
      noTLSVerify: true
  - service: http_status:404
EOF
fi

sing-box check -c "$CONFIG_DIR/config.json"
echo "Configuration ready | UUID: $UUID | Public Key: $PUBLIC_KEY"
exec sing-box run -c "$CONFIG_DIR/config.json"
