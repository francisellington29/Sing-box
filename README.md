<div align="center">

# sing-box多协议代理工具

![Debian](https://img.shields.io/badge/Debian-A81D33?logo=debian&logoColor=white)
![Ubuntu](https://img.shields.io/badge/Ubuntu-E95420?logo=ubuntu&logoColor=white)
![Fedora](https://img.shields.io/badge/Fedora-294172?logo=fedora&logoColor=white)
![Alpine](https://img.shields.io/badge/Alpine-0D597F?logo=alpinelinux&logoColor=white)
![Red Hat](https://img.shields.io/badge/Red%20Hat-EE0000?logo=redhat&logoColor=white)
[![npm](https://img.shields.io/badge/npm-CB3837?logo=npm&logoColor=white)](https://www.npmjs.com/package/node-sbx)
[![PyPI](https://img.shields.io/badge/PyPI-3775A9?logo=pypi&logoColor=white)](https://pypi.org/project/singbox)
[![Docker](https://img.shields.io/badge/Docker-2496ED?&logo=docker&logoColor=white)](https://hub.docker.com/r/eooce/sbx)

sing-box是一个强大的代理脚本，多种环境下使用。它支持多种代理协议（VLESS-reality-verison、VMess-ws-tls(tunnel)、Hysteria2、Tuic），并集成了哪吒(v0/v1)探针功能。

---

Telegram交流反馈群组：https://t.me/eooceu

</div>


# 1：vps一键命令，已集成到ssh工具箱中
* 注意nat小鸡安装完一键脚本之后需手动更改订阅端口和节点端口在允许范围内的端口，否则节点不通
* 可在脚本前添加PORT变量，随脚本一起运行，即可定义端口，需确保PORT端口后面的3个端口可用，否则节点不通
* 可选环境变量PORT CFIP CFPORT

## VPS一键四协议安装脚本
```
bash <(curl -Ls https://raw.githubusercontent.com/eooce/sing-box/main/sing-box.sh)
```
## vps带端口变量运行示列(NAT机)
PORT=开放的端口 确保后面有3个端口可用
```
PORT=你的端口 bash <(curl -Ls https://raw.githubusercontent.com/eooce/sing-box/main/sing-box.sh)
```
### 快捷指令和命令行参数
快捷指令：sb
```
用法: [sb] [参数], 示例: sb -c(查看节点信息)

  sb -c    查看节点信息和订阅链接
  sb -r    重新获取argo临时隧道并更新到订阅
  sb -u    无交互卸载sing-box（含 nginx)
  sb -h    显示此帮助信息
```

## ssh综合工具箱一键脚本
```
bash <(curl -Ls ssh_tool.eooce.com)
```

# 2：Serv00|CT8一键安装脚本,集成哪吒探针,全自动安装
* 官方更新的[ToS](https://forum.serv00.com/d/2787-april-cleaning-and-new-tos),自行斟酌是否安装
* 一键四协议安装脚本，vmess-ws|vmess-ws-tls(argo)|hy2|tuic5默认解锁GPT和奈飞
* 支持自定义哪吒参数、Argo等参数随脚本一起运行
* 列如：UUID=123456 ARGO_DOMAIN=2go.admin.com ARGO_AUTH=abc123 UPLOAD_URL=https://merge.serv00.net
* v0哪吒变量形式:NEZHA_SERVER=nezha.abc.com  v1哪吒变量形式:NEZHA_SERVER=nezha.abc.com:8008,v1不需要NEZHA_PORT变量
* 需要订阅自动上传到汇聚订阅器，需先部署Merge-sub项目，部署时填写UPLOAD_URL环境变量为部署的首页地址,例如：UPLOAD_URL=https://merge.serv00.net
* 客户端跳过证书验证需设置为true，否则hy2和tuic不通

## Serv00|CT8一键四协议安装脚本vmess-ws|vmess-ws-tls(argo)|hy2|tuic5
* 交互式4合1中加入全自动保活服务,只安装1没有保活，安装1和2或者直接安装2
```
bash <(curl -Ls https://raw.githubusercontent.com/eooce/sing-box/main/sb_serv00.sh)
```

## Serv00|CT8一键四协议无交互安装脚本vmess-ws|vmess-ws-tls(argo)|hy2|tuic5，全自动安装节点+全自动保活
* 默认不安装哪吒和TG提醒，如需要，在脚本前添加环境变量随脚本一起运行即可
* 可选环境变量：CHAT_ID BOT_TOKEN UUID NEZHA_SERVER NEZHA_PORT NEZHA_KEY ARGO_DOMAIN ARGO_AUTH CFIP CFPORT SUB_TOKEN
* v0哪吒变量形式:NEZHA_SERVER=nezha.abc.com  v1哪吒变量形式:NEZHA_SERVER=nezha.abc.com:8008,v1不需要NEZHA_PORT变量
* 需要订阅自动上传到汇聚订阅器，需先部署Merge-sub项目，部署时填写UPLOAD_URL环境变量为部署的首页地址,例如：UPLOAD_URL=https://merge.serv00.net
* ARGO_AUTH变量使用json时，ARGO_AUTH=‘json’  需用英文输入状态下的单引号包裹，例如：ARGO_AUTH='{"AccountTag":"123","TunnelSecret":"123","TunnelID":"123"}' 
```
bash <(curl -Ls https://raw.githubusercontent.com/eooce/sing-box/main/sb4.sh)
```

* 带TG提醒、哪吒v1、argo固定隧道运行示列,里面的参数替换为自己的，不需要的变量直接删除,固定隧道密钥可以为token或json
```
CHAT_ID=12345 BOT_TOKEN=5678:AA812jqIA NEZHA_SERVER=nezha.abc.com:8008 NEZHA_KEY=abc123 ARGO_DOMAIN=abc.2go.com ARGO_AUTH='{"AccountTag":"123","TunnelSecret":"123","TunnelID":"123"}' bash <(curl -Ls https://github.com/eooce/Sing-box/releases/download/00/sb4.sh)
```


## Serv00|CT8一键三协议安装脚本vless-reality|hy2|tuic5
```
bash <(curl -Ls https://raw.githubusercontent.com/eooce/sing-box/test/sb_00.sh)
```

## Serv00|CT8 hysteria2无交互一键安装脚本
* 复制脚本回车全自动安装节点+全自动保活
* 默认不安装哪吒和TG提醒，如需要，在脚本前添加环境变量随脚本一起运行即可,v1不需要NEZHA_PORT变量
* v0哪吒变量形式:NEZHA_SERVER=nezha.abc.com  v1哪吒变量形式:NEZHA_SERVER=nezha.abc.com:8008
* 可选变量：CHAT_ID BOT_TOKEN UUID NEZHA_SERVER NEZHA_PORT NEZHA_KEY SUB_TOKEN
```
bash <(curl -Ls https://github.com/eooce/Sing-box/releases/download/00/2.sh)
```

## Serv00|CT8 tuic无交互一键安装脚本
* 复制脚本回车全自动安装节点+全自动保活
* 默认不安装哪吒和TG提醒，如需要，在脚本前添加环境变量随脚本一起运行即可,v1不需要NEZHA_PORT变量
* v0哪吒变量形式:NEZHA_SERVER=nezha.abc.com  v1哪吒变量形式:NEZHA_SERVER=nezha.abc.com:8008
* 可选变量：CHAT_ID BOT_TOKEN UUID NEZHA_SERVER NEZHA_PORT NEZHA_KEY SUB_TOKEN

```
bash <(curl -Ls https://github.com/eooce/Sing-box/releases/download/00/tu.sh)
```

## Serv00|CT8 vmess-ws-tls(argo)一键脚本
* 复制脚本回车全自动安装节点+全自动保活
* 默认不安装哪吒和TG提醒，如需要，在脚本前添加环境变量随脚本一起运行即可,v1不需要NEZHA_PORT变量
* v0哪吒变量形式:NEZHA_SERVER=nezha.abc.com  v1哪吒变量形式:NEZHA_SERVER=nezha.abc.com:8008
* 可选变量：CHAT_ID BOT_TOKEN UUID ARGO_DOMAIN ARGO_AUTH NEZHA_SERVER NEZHA_PORT NEZHA_KEY CFIP CFPORT SUB_TOKEN 

```
bash <(curl -Ls https://github.com/eooce/Sing-box/releases/download/00/00_vm.sh)
```




# 3：游戏机hosting
## sing-box玩具四合一，默认解锁GPT和奈飞
* node,python,java,go环境的游戏玩具搭建singbox节点，集成哪吒探针服务
* 玩具默认vmess-argo ，支持多端口的玩具可自行添加端口变量同时开启4协议节点
* 对应文件夹即对应环境请下载对应文件夹里的文件上传并赋予权限，修改变量后运行
* ARGO_DOMAIN和ARGO_AUTH两个变量其中之一为空即启用临时隧道，反之则使用固定隧道
* 无需设置NEZHA_TLS,当哪吒端口为{443,8443,2096,2087,2083,2053}其中之一时，自动开启tls

## 游戏机hosting可选变量
  | 变量名        | 是否必须 | 默认值 | 备注 |
  | ------------ | ------ | ------ | ------ |
  | PORT         | 否 |  3000  |http订阅端口，对应的主运行文件中修改，列如：index.js,app.py中 |
  | ARGO_PORT    | 否 |  8001  |argo隧道端口，固定隧道token需和cloudflare后台设置的一致      |
  | UUID         | 否 | bc97f674-c578-4940-9234-0a1da46041b9|节点UUID和哪吒v1的UUID      |
  | NEZHA_SERVER | 否 |        | 哪吒服务端域名，v0:nz.aaa.com  v1: nz.aaa.com:8008       |
  | NEZHA_PORT   | 否 |  5555  | 哪吒端口为{443,8443,2096,2087,2083,2053}其中之一时，开启tls|
  | NEZHA_KEY    | 否 |        | 哪吒客户端KEY 或v1的NZ_CLIENT_SECRET                     |
  | ARGO_DOMAIN  | 否 |        | argo固定隧道域名，留空即启用临时隧道                        |
  | ARGO_AUTH    | 否 |        | argo固定隧道json或token，留空即启用临时隧道                 |
  | CFIP         | 否 |skk.moe | 节点优选域名或ip                                         |
  | CFPORT       | 否 |  8443  |节点端口                                                 |
  | HY2_PORT     | 否 |        | hy2端口,支持多端口的玩具可以填写，不填写该节点不通             |
  | REALITY_PORT | 否 |        | vless-reality端口，支持多端口的玩具可以填写，不填写该节点不通   |
  | TUIC_PORT    | 否 |        | tuic-v5端口，支持多端口的玩具可以填写，不填写该节点不通         |

## 游戏机hostong节点输出
* 输出sub.txt节点文件，可直接导入V2ray，nekbox，小火箭等代理软中
* 订阅：默认不开启，多端口玩具可开启：分配的域名:http端口/sub,前缀不是https，而是http，例如http://www.google.com:1234/sub

## ⚠️ 免责声明
* 本程序仅供学习了解, 非盈利目的，请于下载后 24 小时内删除, 不得用作任何商业用途, 文字、数据及图片均有所属版权, 如转载须注明来源。
* 使用本程序必循遵守部署免责声明，使用本程序必循遵守部署服务器所在地、所在国家和用户所在国家的法律法规, 程序作者不对使用者任何不当行为负责。

## 赞助
* 感谢[YXVM](https://yxvm.com/aff.php?aff=764)提供赞助 [NodeSupport](https://github.com/NodeSeekDev/NodeSupport)
---

## ⭐ Star History

感谢所有为本项目点亮 Star 的朋友们！🌟

[![Star History Chart](https://api.star-history.com/svg?repos=eooce/Sing-box&type=Date)](https://star-history.com/#eooce/Sing-box&Date)

# 4：Docker Compose 部署

除了主机安装脚本，本仓库根目录也提供 Docker Compose 部署：sing-box 多协议代理、Cloudflare Argo 隧道和订阅服务。

## 协议支持

- VLESS-Reality (TCP)
- VMess-WS (通过 Argo 隧道)
- Hysteria2 (UDP)
- TUIC (UDP)
- SOCKS5 (用户名/密码认证，TCP/UDP)
- AnyTLS (TLS)
- Shadowsocks-2022 (TCP/UDP；支持 AES-128-GCM、AES-256-GCM、ChaCha20-Poly1305)

以上七种入站默认全部启用。SOCKS5 用户名/密码和 SS2022 密钥会生成并保存在 Docker volume 中，也可在 `.env` 中自定义。

## 快速开始

```bash
cp .example.env .env
vi .env
docker compose up -d
```

查看节点信息：

```bash
docker compose logs nginx | grep -A 20 "节点信息"
# 或
cat output/url.txt
```

## Docker 配置

端口和其他选项在 `.env` 中设置。主要端口默认值：

| 变量 | 默认值 | 用途 |
|------|-------:|------|
| `VLESS_PORT` | 21345 | VLESS-Reality (TCP) |
| `VMESS_PORT` | 8001 | VMess-WS 内部端口，经 Argo 转发 |
| `HY2_PORT` | 21348 | Hysteria2 (UDP) |
| `TUIC_PORT` | 21347 | TUIC (UDP) |
| `NGINX_PORT` | 21346 | 订阅服务 |
| `SOCKS5_PORT` | 21349 | SOCKS5 (TCP/UDP) |
| `ANYTLS_PORT` | 21350 | AnyTLS (TCP) |
| `SS2022_PORT` | 21351 | Shadowsocks-2022 (TCP/UDP) |

Argo 临时隧道留空 `ARGO_AUTH` 和 `ARGO_DOMAIN`；固定隧道根据 Cloudflare 配置填写 token 或 JSON 凭证和域名。VMess 通过 Argo 转发，不需要额外开放 VMESS_PORT。

SOCKS5、AnyTLS、Shadowsocks-2022 可分别用 `ENABLE_SOCKS5=false`、`ENABLE_ANYTLS=false`、`ENABLE_SS2022=false` 关闭。关闭后若不需要保留对应的 Docker 端口映射，也应从 `docker-compose.yml` 移除该协议对应的 `ports` 项。

### WARP 分流

默认所有流量直连。通过 `WARP_RULES` 选择需要经 Cloudflare WARP 出站的规则集：

```bash
WARP_RULES=openai,netflix,claude
```

可用值：`claude`、`gemini`、`openai`、`tiktok`、`twitter`、`google`、`telegram`、`youtube`、`netflix`。启用分流后，sing-box 需要从对应地址下载规则集；如果规则源不可达，代理服务可能无法启动。

### SOCKS5/HTTP 出站代理

可配置一个 SOCKS5 或 HTTP 代理作为出站，并设置全局代理或按规则集分流：

```bash
PROXY_TYPE=socks
PROXY_SERVER=proxy.example.com
PROXY_PORT=1080
PROXY_USERNAME=myuser
PROXY_PASSWORD=mypassword
PROXY_TAG=proxy-out
PROXY_ALL=false
PROXY_RULES=openai,netflix
```

`PROXY_TYPE` 支持 `socks`、`socks5`、`http`。账号密码可以同时留空；`PROXY_RULES` 与 `WARP_RULES` 使用相同规则集名称，且不能重复指定同一规则集。`PROXY_ALL=true` 不能与 `WARP_RULES` 或 `PROXY_RULES` 同时使用。

## Docker 常用操作

```bash
docker compose logs -f
docker compose restart
docker compose down       # 停止但保留数据
docker compose pull && docker compose up -d
```

每次启动会依据 `.env` 重新生成 sing-box 配置；`sba-docker_sing-box-data` volume 保留 UUID、订阅密码、Reality 密钥和证书，并沿用此前在 `sba-docker/` 目录启动时的 volume 名称。更新仓库后运行 `git pull && docker compose pull && docker compose up -d`。不要执行 `docker compose down -v`，除非要重置身份数据。
