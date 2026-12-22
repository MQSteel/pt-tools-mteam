# pt-tools-mteam

[pt-tools](https://github.com/sunerpy/pt-tools)（馒头 M-Team 场景特化版）——基于上游 **v1.4.0**（MIT）的刷流调度补丁，针对 M-Team 的保种口径调校，已在家庭 NAS 长期做种环境实测。

> ⚠️ 本仓库**不包含完整源码**，是「补丁 + 构建说明」仓库。基座请用上游项目，补丁基于 tag `v1.4.0`（commit `564e9c0`）制作并验证可干净应用。

## 为什么特化

上游刷流是通用策略。在 M-Team 长期保种实践中遇到两类问题，做了针对性改造：

### 1. 有效剩余跟踪 + cleanupToFloor（v4 改造）

上游磁盘闸门是固定阈值，特化版改为动态模型：

- **有效剩余跟踪**：`effectiveFree = freeNow - pendingNow - reservedNow`，每投一个种子前重算
- **逐个投递**：按时间顺序一次投 1 个种子，不再用 PushBudgetGB 固定预算
- **cleanupToFloor**：突破 100G 底线时触发清理，强制 withData=true，每轮最多删 1 个
- **freed/recordSum 双口径**：freed=实际腾出磁盘字节（用 fresh fallback），recordSum=记录体积（sum bt.SizeBytes）
- **共用降级 vs 体积未知**：用 removeLocked 返回的 withData 布尔区分，不再用 recordSize>0 反推

### 2. 停滞淘汰（stale elimination）

独立规则，只清真正停滞的做种，**四条件同时满足**才动手：

- 做种 ≥ 84 小时 **且** 速度 < 10 KB/s **且** 停滞 ≥ 6 小时 **且** 近 24h 上传 < 1 GB
- 每轮最多删除 1 个（防误删）

上述默认参数是我们家庭环境的口径；**不同站点口径不同，请按需修改代码中对应常量**后再使用。

## 使用方法

### 方式一：Docker 构建（推荐）

```bash
# 1. 克隆上游 v1.4.0
git clone --depth 1 --branch v1.4.0 https://github.com/sunerpy/pt-tools.git
cd pt-tools

# 2. 应用 M-Team 特化补丁（已验证可干净应用）
git apply /path/to/pt-tools-mteam/patches/steel-mteam-brush.patch

# 3. 应用 v4 投递逻辑改造补丁
git apply /path/to/pt-tools-mteam/patches/brush_refactor_v4.patch

# 4. 用上游 Dockerfile 构建（多阶段：node 前端 + golang 后端）
#    国内网络可传镜像源加速：
docker build \
  --build-arg BUILD_IMAGE=docker.m.daocloud.io/library/golang:1.26.12 \
  --build-arg BASE_IMAGE=docker.m.daocloud.io/library/alpine:3.20.3 \
  --build-arg NODE_IMAGE=docker.m.daocloud.io/library/node:25.2.0-alpine \
  -t pt-tools-mteam:latest .

# 5. 运行（Web UI 默认 8080 端口；数据持久化见 docs/DEPLOYMENT.md）
docker run -d --name pt-tools -p 8080:8080 pt-tools-mteam:latest
```

也可以直接跑 `scripts/apply-and-build.sh`，一键完成 克隆 → 打补丁 → Docker 构建。

### 方式二：复用预编译产物（Dockerfile.steel）

手头已有后端二进制（`dist/pt-tools-linux-amd64`）与前端产物（`web/static/dist`）时，可用本仓库 `Dockerfile.steel` 快速打包（Alpine 底座，容器内免编译）——这是我们自己部署迭代用的快速路径。

## 改动文件清单

### steel-mteam-brush.patch（基础补丁）
| 文件 | 改动 |
|---|---|
| `scheduler/brush_smart.go` | +150 动态警戒线核心 |
| `scheduler/brush_monitor.go` | +99 停滞淘汰 |
| `models/brush.go` | +36 数据模型字段 |
| `internal/push.go` | +29 预算 / 硬约束联动 |
| `web/api_brush.go` | +28 API 参数透传 |
| `.dockerignore` + 3 个测试文件 | 配套调整 |

### brush_refactor_v4.patch（v4 投递逻辑改造）
| 文件 | 改动 |
|---|---|
| `scheduler/brush_monitor.go` | 去掉 PushBudgetGB，改为有效剩余跟踪 + cleanupToFloor |
| `scheduler/brush_smart.go` | cleanupToFloor 实现 + 每轮删除上限 1 + freed/recordSum 双口径 |
| `scheduler/testhelpers_test.go` | 测试夹具补字段（freeSpaceErr / pendingBytes / pendingErr） |
| `scheduler/brush_floor_cleanup_test.go` | a-h 场景测试 + 回归测试 + 变异自检 |
| 其他测试文件 | 配套调整 |

## 上游与许可

- 上游项目：[sunerpy/pt-tools](https://github.com/sunerpy/pt-tools)，MIT 许可（Copyright © 2024 sunerpy）——本仓库补丁层为衍生作品，同样以 MIT 发布，LICENSE 保留上游版权原文
- 本项目为社区自托管工具，**与任何 PT 站点无官方关联**；仅操作你自己持有的账号，使用前请阅读你所用站点的服务条款
- 「馒头 / M-Team」字样仅描述适用场景，不代表站点方授权或背书