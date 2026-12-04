# Crane Cloud (cranecloud.io) 部署镜像：Node.js 前置层 + Xray，VLESS+WS+TLS。
# 构建时从 Release 附件下载 xray 二进制并打进镜像（仓库里不放二进制，
# 避开 GitHub 网页上传 25MB 上限）；运行期只读环境变量 UUID / WSPATH / PORT。
# 平台在边缘终结 TLS，容器内只需明文 HTTP/WS：server.js 监听 $PORT（默认 8080，
# 部署表单里填的端口须一致），/ 回 200（覆盖平台健康检查若为 HTTP 检查），
# $WSPATH 的 WS Upgrade 透传给本机 Xray。
FROM node:22-alpine
RUN mkdir -p /app \
 && apk add --no-cache curl ca-certificates \
 && curl -fsSL -o /app/xray "https://github.com/fjssmsyxx-design/eurobase-xray/releases/download/xray-v26.10.31/xray" \
 && chmod 755 /app/xray \
 && test "$(stat -c%s /app/xray)" -gt 30000000 \
 && echo "xray build-time download OK"
WORKDIR /app
COPY server.js config.json.template package.json ./
EXPOSE 8080
CMD ["node", "server.js"]
