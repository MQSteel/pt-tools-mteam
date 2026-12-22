#!/usr/bin/env bash
# 一键构建 pt-tools-mteam：克隆上游 v1.4.0 → 应用 M-Team 特化补丁 → Docker 构建
#
# 可用环境变量：
#   UPSTREAM_URL  上游仓库地址（默认 GitHub）
#   UPSTREAM_TAG  基线 tag（默认 v1.4.0，补丁基于此版本制作）
#   BUILD_DIR     构建工作目录（默认 <仓库>/_build）
#   IMAGE_NAME    输出镜像名（默认 pt-tools-mteam:latest）
#   BUILD_IMAGE / BASE_IMAGE / NODE_IMAGE  镜像源（国内网络建议传 daocloud 等镜像）
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/sunerpy/pt-tools.git}"
UPSTREAM_TAG="${UPSTREAM_TAG:-v1.4.0}"
BUILD_DIR="${BUILD_DIR:-$REPO_DIR/_build}"
IMAGE_NAME="${IMAGE_NAME:-pt-tools-mteam:latest}"

echo "==> [1/4] 克隆上游 $UPSTREAM_TAG"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
git clone --depth 1 --branch "$UPSTREAM_TAG" "$UPSTREAM_URL" "$BUILD_DIR/src"

echo "==> [2/4] 应用 M-Team 特化补丁（基础）"
git -C "$BUILD_DIR/src" apply "$REPO_DIR/patches/steel-mteam-brush.patch"

echo "==> [3/4] 应用 v4 投递逻辑改造补丁"
git -C "$BUILD_DIR/src" apply "$REPO_DIR/patches/brush_refactor_v4.patch"

echo "==> [4/4] Docker 构建（上游 Dockerfile 多阶段构建）"
docker build \
  ${BUILD_IMAGE:+--build-arg BUILD_IMAGE="$BUILD_IMAGE"} \
  ${BASE_IMAGE:+--build-arg BASE_IMAGE="$BASE_IMAGE"} \
  ${NODE_IMAGE:+--build-arg NODE_IMAGE="$NODE_IMAGE"} \
  -t "$IMAGE_NAME" "$BUILD_DIR/src"

echo ""
echo "✅ 完成：$IMAGE_NAME"
echo "   运行：docker run -d --name pt-tools -p 8080:8080 $IMAGE_NAME"
echo "   数据持久化 / 备份 / 常用命令见 docs/DEPLOYMENT.md"