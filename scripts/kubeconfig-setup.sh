#!/bin/bash
# ============================================================
# Kubeconfig 初始化脚本
# 支持 KUBECONFIG_TEST / KUBECONFIG_PROD 独立配置，回退到 KUBECONFIG
# 支持 base64 编码和明文两种格式
# ============================================================

set -euo pipefail

KUBECONFIG_DIR="${HOME}/.kube"
KUBECONFIG_PATH="${KUBECONFIG_DIR}/config"

mkdir -p "$KUBECONFIG_DIR"

# --- 选择 KUBECONFIG 源 ---
if [ -n "${KUBECONFIG_ENV_FILE:-}" ]; then
  echo "使用独立 KUBECONFIG 文件: ${KUBECONFIG_ENV_FILE}"
  cp "${KUBECONFIG_ENV_FILE}" "$KUBECONFIG_PATH"
elif [ -n "${KUBECONFIG_TEST:-}" ] && [ "${K8S_NAMESPACE:-}" = "${K8S_TEST_NAMESPACE:-}" ]; then
  echo "使用 KUBECONFIG_TEST"
  KUBECONFIG_SOURCE="$KUBECONFIG_TEST"
elif [ -n "${KUBECONFIG_PROD:-}" ] && [ "${K8S_NAMESPACE:-}" = "${K8S_PROD_NAMESPACE:-}" ]; then
  echo "使用 KUBECONFIG_PROD"
  KUBECONFIG_SOURCE="$KUBECONFIG_PROD"
elif [ -n "${KUBECONFIG:-}" ]; then
  echo "使用通用 KUBECONFIG"
  KUBECONFIG_SOURCE="$KUBECONFIG"
else
  echo "错误: KUBECONFIG / KUBECONFIG_TEST / KUBECONFIG_PROD 均未设置"
  exit 1
fi

# --- 编码解码与写入 ---
if [ -n "${KUBECONFIG_SOURCE:-}" ]; then
  if echo "$KUBECONFIG_SOURCE" | base64 -d > /dev/null 2>&1; then
    echo "KUBECONFIG 为 base64 编码，正在解码..."
    echo "$KUBECONFIG_SOURCE" | base64 -d > "$KUBECONFIG_PATH"
  else
    echo "KUBECONFIG 为明文，直接写入..."
    echo "$KUBECONFIG_SOURCE" > "$KUBECONFIG_PATH"
  fi
fi

chmod 600 "$KUBECONFIG_PATH"

# --- 验证 ---
if command -v kubectl &> /dev/null; then
  echo "当前 K8s Context:"
  kubectl config current-context 2>/dev/null || echo "无法获取当前 context"
else
  echo "kubectl 未安装，跳过验证"
fi

echo "Kubeconfig 已写入: $KUBECONFIG_PATH"
