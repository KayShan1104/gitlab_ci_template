#!/bin/bash
# ============================================================
# K8s 模板渲染脚本
# 从远程模板仓库或本地 k8s/ 目录读取 YAML，用 envsubst 渲染变量
# ============================================================

set -euo pipefail

TEMPLATE_DIR="/tmp/k8s-templates"
OUTPUT_DIR="${OUTPUT_DIR:-/tmp/k8s-rendered}"

mkdir -p "$TEMPLATE_DIR" "$OUTPUT_DIR"

# --- 确定模板来源 ---
if [ -d "k8s" ] && [ "$(ls -A k8s 2>/dev/null)" ]; then
  echo "使用项目本地 k8s/ 目录"
  cp k8s/*.yaml "$TEMPLATE_DIR/" 2>/dev/null || true
else
  echo "从 CI 模板仓库拉取 K8s 配置..."
  TEMPLATES_PATH="${CI_PROJECT_ROOT_NAMESPACE}%2Fci-templates"
  API_URL="${CI_API_V4_URL:-https://gitlab.example.com/api/v4}"
  TEMPLATES_REF="${K8S_TEMPLATE_REF:-main}"

  for f in deployment service configmap ingress; do
    echo "获取 ${f}.yaml ..."
    curl --fail --silent --show-error \
      --header "JOB-TOKEN: ${CI_JOB_TOKEN}" \
      "${API_URL}/projects/${TEMPLATES_PATH}/repository/files/k8s%2F${f}.yaml/raw?ref=${TEMPLATES_REF}" \
      -o "${TEMPLATE_DIR}/${f}.yaml" || echo "警告: 无法获取 ${f}.yaml"
  done
fi

# --- 设置默认变量 ---
export K8S_SERVICE="${K8S_SERVICE:-${CI_PROJECT_NAME}}"
export K8S_NAMESPACE="${K8S_NAMESPACE:-${CI_PROJECT_NAME}-prod}"
export CONTAINER_PORT="${CONTAINER_PORT:-8000}"
export SERVICE_PORT="${SERVICE_PORT:-80}"
export HEALTH_CHECK_PATH="${HEALTH_CHECK_PATH:-/health}"
export CPU_REQUEST="${CPU_REQUEST:-500m}"
export CPU_LIMIT="${CPU_LIMIT:-1000m}"
export MEMORY_REQUEST="${MEMORY_REQUEST:-512Mi}"
export MEMORY_LIMIT="${MEMORY_LIMIT:-1Gi}"
export REPLICAS="${REPLICAS:-2}"
export ROLLOUT_TIMEOUT="${ROLLOUT_TIMEOUT:-300s}"
export IMAGE_TAG="${IMAGE_TAG:-latest}"

# --- 渲染并应用 ---
for f in deployment service ingress; do
  if [ -f "${TEMPLATE_DIR}/${f}.yaml" ]; then
    echo "渲染 ${f}.yaml ..."
    cat "${TEMPLATE_DIR}/${f}.yaml" | envsubst > "${OUTPUT_DIR}/${f}.yaml"
    echo "应用 ${f}.yaml ..."
    kubectl apply -f "${OUTPUT_DIR}/${f}.yaml"
  else
    echo "跳过 ${f}.yaml (文件不存在)"
  fi
done

# --- ConfigMap 根据环境选择 ---
if [ "${K8S_NAMESPACE}" = "${K8S_PROD_NAMESPACE}" ] && [ -n "${K8S_CONFIGMAP_PROD}" ]; then
  CONFIGMAP_SOURCE="${K8S_CONFIGMAP_PROD}"
  echo "生产环境: 使用 K8S_CONFIGMAP_PROD"
elif [ "${K8S_NAMESPACE}" = "${K8S_TEST_NAMESPACE}" ] && [ -n "${K8S_CONFIGMAP_TEST}" ]; then
  CONFIGMAP_SOURCE="${K8S_CONFIGMAP_TEST}"
  echo "测试环境: 使用 K8S_CONFIGMAP_TEST"
elif [ -f "${TEMPLATE_DIR}/configmap.yaml" ]; then
  CONFIGMAP_SOURCE="${TEMPLATE_DIR}/configmap.yaml"
  echo "使用模板 configmap.yaml"
else
  echo "跳过 configmap (文件未设置)"
fi

if [ -n "${CONFIGMAP_SOURCE:-}" ]; then
  if [ -f "$CONFIGMAP_SOURCE" ]; then
    echo "渲染 configmap ..."
    cat "${CONFIGMAP_SOURCE}" | envsubst > "${OUTPUT_DIR}/configmap.yaml"
  else
    echo "$CONFIGMAP_SOURCE" | envsubst > "${OUTPUT_DIR}/configmap.yaml"
  fi
  echo "应用 configmap ..."
  kubectl apply -f "${OUTPUT_DIR}/configmap.yaml"
fi

echo "=== K8s 配置渲染并应用完成 ==="
