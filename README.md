# Crane Cloud (#42) — VLESS+WS+TLS 节点配方（未部署）

日期：2026-12-04。状态：**镜像文件已写好并本地验证通过；Crane 账号已注册验证（2026-12-04 19:05）；未部署，未花钱。镜像走 GHCR（见下）。**

## 平台（调研 2026-12-04，网页 + 文档）

- Crane Cloud（cranecloud.io），乌干达坎帕拉 Makerere University 的开源多云 / Kubernetes 平台，面向非洲。部署方式：把应用打成 Docker 镜像，面板填镜像名部署。
- 部署流程（docs.cranecloud.io，Deploy single application）：建 Project（选 Datacenter location）→ New App → 填应用名 → Image configuration（公开镜像只填镜像名和 tag；私有镜像要勾 Private Image 并填用户名/邮箱/密码/Registry）→ Port（填应用监听的端口，留空默认 80；**这里填 8080**）→ Replicas（默认 1）→ Entry Command（可覆盖镜像的 CMD）→ Environment Variables（逐条加或批量导入）→ Deploy。
- 域名：部署后平台分配形如 `<应用名>-<hash>.renu-01.cranecloud.io` 的域名（用户提供；renu 是乌干达科研教育网 RENU 的集群）。边缘终结 TLS，容器内只需明文 HTTP/WS。
- 另有 MIRA 部署（传 zip 代码自动容器化）和 CLI（`pip install cranecloud`），本次不用——直接推 GHCR 镜像最可控。
- 免费层：**未从公开页面证实**。官网首页和文档均无定价/免费额度页；用户说邮箱注册、免卡——注册时须在面板核实是否有免费额度/试用、以及不付费时应用是否持续运行。不要假设永久免费。
- 条款（全文已读，https://cranecloud.io/terms-of-service ，最后更新 2021-05-01）：只有通用行为规则（违法内容、病毒、冒充等），**全文无 proxy / VPN / tunnel / VLESS / Xray 字眼**，无明文代理禁令，属灰色地带（同 Unbroker）。但 §9 允许平台自行决定随时终止访问——纸面无禁令不等于不会执法，按舰队规则以实际执法为准。
- 未知（部署时核实）：应用闲置是否休眠；每应用 CPU/内存/出站流量额度；平台是否注入 PORT 环境变量（本配方默认 8080，环境变量可覆盖）；Datacenter 下拉里是否有 renu-01 可选。

## 镜像（本目录）

- `Dockerfile`——node:22-alpine；构建时从 Release 附件下载 xray 26.10.31 打进镜像（已核实附件 35,151,996 字节；Dockerfile 内有 >30MB 校验）；`COPY server.js config.json.template package.json`；EXPOSE 8080；CMD `node server.js`。
- `server.js`——Node.js 前置层（零依赖）：读 UUID（必需，环境变量优先，其次 local.env）与 WSPATH（默认 `/tk-rail`，环境变量可覆盖）；用模板生成 config.json（xray 内部端口 10000）；拉起 xray；监听 0.0.0.0:$PORT（默认 8080），`/` 与 `/health` 返回 200，WSPATH 的 WS Upgrade 原样透传给本机 xray。缺 xray 时会运行时下载（正常情况下构建时已打进镜像）。
- `config.json.template`——VLESS+WS 单客户端，端口 `${PORT}`，UUID `<UUID>`，路径 `<WSPATH>`，freedom 出站。无 TLS（边缘终结）。
- `package.json`——仅声明入口与 Node 版本，无依赖。
- 本目录不含真实 UUID 与凭据（只有 `<UUID>` / `<WSPATH>` 占位符）。local.env、xray 二进制、生成的 config.json 不要提交进仓库。

## GHCR 推送状态（2026-12-04 19:02 用户选 GHCR）

- 本 VM 没有 docker（`docker: command not found`，无 podman/buildah），也没有 Docker Hub 登录；apt 安装 docker.io 经代理极慢已终止。改走 GHCR：仓库 fjssmsyxx-design/crane-xray 含 `.github/workflows/build-push.yml`，推到 main 即由 Actions 构建并推送到 `ghcr.io/fjssmsyxx-design/crane-xray:latest`（GITHUB_TOKEN，packages: write）。
- 注意：首次推送后包默认可能是私有，须在包设置里改成公开，否则 Crane Cloud 拉不到。
- 部署时面板填写：镜像 `ghcr.io/fjssmsyxx-design/crane-xray:latest`，端口 `8080`，环境变量 `UUID=<节点 UUID>`（WSPATH 不填即默认 `/tk-rail`）。

## 本地验证（2026-12-04，xray 26.10.31）

- `node --check server.js` 通过；模板填入测试值后是合法 JSON；`xray run -test` 输出 `Configuration OK`（仅 WS 已弃用警告，与舰队其他节点一致）。
- 前置层实测（本机，UUID/WSPATH 测试值，端口 18080）：`/` 与 `/health` 均 200；生成的 config.json 端口 10000、路径 /tk-rail、1 个客户端；日志 `config.json written` 与 `front listening on 0.0.0.0:18080`。
- xray 下载地址已验证：Release 附件 302 跳转后 Content-Length 35,151,996，与配方一致。

## 部署后验收（按舰队标准）

- 真实客户端连通 `generate_204` ×3、example.com 200、5 MB 下载测速；出口 IP 与国家/城市经 ≥3 个数据库核对（预期乌干达坎帕拉）；**手机实测为最终判定**。
- 节点链接格式：`vless://<UUID>@<分配域名>:443?encryption=none&security=tls&sni=<分配域名>&type=ws&path=%2Ftk-rail#Crane-UG`。交付物放 `files/delivered/`（节点链接 + QR + 订阅），凭据只存 600 文件。

## 风险

- 免费层未证实：若注册后发现要付费或额度极小，按零消费硬线停手。
- 平台可自行终止访问（ToS §9）；若部署被点名执法，停手不换号绕行。
- 若部署表单要求填 CPU/内存，选最小档；注意应用闲置休眠与否，验收时留意。
