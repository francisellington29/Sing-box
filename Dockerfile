FROM docker:26-dind

# 安装 docker-compose 和必要工具
RUN apk add --no-cache \
    docker-compose \
    bash \
    curl

# 设置工作目录
WORKDIR /app

# 复制项目文件
COPY . .

# 暴露端口
EXPOSE 443 8080

# 默认命令
CMD ["docker-compose", "up"]
