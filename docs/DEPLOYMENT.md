# 部署说明（通用版）

> 本文档只写通用做法。我们家庭环境的实际部署（内网地址、账户、盘位）不在此列。

## 前提

- 一台能跑 Docker 的机器（Linux 即可；我们在飞牛 fnOS NAS 上长期运行）
- qBittorrent 与 Transmission 至少其一在运行（pt-tools 统一管理两者，地址在 Web UI 里配置）
- 你自己的 PT 站点账号（cookie 在 Web UI 里自行配置，本仓库不提供任何站点凭据）

## 构建与运行

```bash
# 构建（见 README 两种方式）
scripts/apply-and-build.sh
# 国内网络加速示例：
BUILD_IMAGE=docker.m.daocloud.io/library/golang:1.26.12 \
BASE_IMAGE=docker.m.daocloud.io/library/alpine:3.20.3 \
NODE_IMAGE=docker.m.daocloud.io/library/node:25.2.0-alpine \
  scripts/apply-and-build.sh

# 运行（带数据持久化）
docker run -d --name pt-tools \
  -p 8080:8080 \
  -v pt-tools-data:/app/.pt-tools \
  pt-tools-mteam:latest
```

打开 `http://<机器IP>:8080` 进入 Web UI，按界面引导配置下载器地址与站点信息。

## 数据与备份

容器内数据目录（我们实测部署的挂载方式）：

| 容器内路径 | 内容 | 建议 |
|---|---|---|
| `/app/.pt-tools/` | 配置、`torrents.db`（SQLite）、`backups/`、`logs/` | 挂 volume 持久化 |
| `/root/.pt-tools/` | 运行数据 | 挂 volume 持久化 |

内置命令（`pt-tools <子命令>`）：

- `db` —— 数据库备份与恢复（**换机/升级前先备份**）
- `secret` —— AES 密钥管理（备份与恢复；**密钥丢了加密数据解不开**）
- `clean` —— 清理日志 / 暂存种子 / 旧备份
- `task` —— 任务管理
- `mcp` —— 把运行中的实例的 MCP 工具接到标准输入输出（供 AI agent 集成）
- `relay` —— 远程访问 relay（自建）
- `version` —— 版本信息

## 升级

1. `pt-tools db` 备份数据库 + `secret` 备份密钥
2. 拉新基线重新打补丁构建（若上游发新版，补丁可能需要适配——我们的补丁基于 v1.4.0）
3. 替换镜像重启容器，恢复数据后在 Web UI 验证

## 安全提醒

- Web UI 默认监听 8080，**不要直接暴露公网**；需要远程访问用上游的 relay 或自己加反代 + 认证
- 站点 cookie 等同账号凭据，数据目录权限收紧（我们部署用 600/700）
