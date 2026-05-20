# CI/CD 变量配置指南

本文档说明如何统一管理和自动化配置 CI/CD 模板所需的变量。

## 变量说明

### 必需变量（Group 级配置）

| 变量 | 说明 | 示例 | 级别 |
|------|------|------|------|
| `ACR_USERNAME` | 阿里云 ACR 用户名 | `jia_new` | 全局统一 |
| `ACR_PASSWORD` | 阿里云 ACR 固定密码 | (Masked) | 全局统一 |
| `ALIYUN_AK` | 阿里云 AccessKey ID（ACR 仓库自动创建） | `LTAI...` | 全局统一 |
| `ALIYUN_AS` | 阿里云 AccessKey Secret（ACR 仓库自动创建） | (Masked) | 全局统一 |
| `KUBECONFIG_TEST` | 测试环境 K8s 配置 | (base64, Masked) | 项目自定义 |
| `KUBECONFIG_PROD` | 生产环境 K8s 配置 | (base64, Masked) | 项目自定义 |

### 可选变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `KUBECONFIG` | `""` | K8s 集群配置（通用回退） |
| `KUBECONFIG_ENV_FILE` | `""` | 独立 KUBECONFIG 文件路径 |
| `K8S_SERVICE` | `${CI_PROJECT_NAME}` | K8s 部署服务名 |
| `K8S_TEST_NAMESPACE` | `${CI_PROJECT_NAME}-test` | 测试环境命名空间 |
| `K8S_PROD_NAMESPACE` | `${CI_PROJECT_NAME}-prod` | 生产环境命名空间 |
| `ACR_REGISTRY` | `jia-image-registry.cn-beijing.cr.aliyuncs.com` | ACR 仓库地址 |
| `ACR_NAMESPACE` | `jia_new` | ACR 命名空间 |
| `ACR_URL` | `$ACR_REGISTRY/$ACR_NAMESPACE` | 完整 ACR 地址 |
| `IMAGE_NAME` | `${CI_PROJECT_NAME}` | 镜像名 |
| `ACR_REPO_NAME` | `${CI_PROJECT_NAME}` | ACR 仓库名 |
| `DOCKERFILE_PATH` | `Dockerfile` | Dockerfile 路径 |
| `HEALTH_CHECK_PATH` | `/health` | 健康检查路径 |
| `CONTAINER_PORT` | `8000` | 容器端口 |
| `SERVICE_PORT` | `80` | K8s Service 端口 |
| `CPU_REQUEST` | `500m` | CPU 请求 |
| `CPU_LIMIT` | `1000m` | CPU 限制 |
| `MEMORY_REQUEST` | `512Mi` | 内存请求 |
| `MEMORY_LIMIT` | `1Gi` | 内存限制 |
| `REPLICAS` | `2` | 副本数 |
| `ROLLOUT_TIMEOUT` | `300s` | 部署超时 |
| `TEST_COMMAND` | `python -m pytest tests/ -v --tb=short` | 测试命令 |
| `ENABLE_COVERAGE` | `false` | 是否生成覆盖率报告 |
| `LINT_COMMAND` | `""` | 自定义 lint 命令 |
| `LINT_IN_CONTAINER` | `false` | 是否在容器中执行 lint |
| `LINT_IMAGE` | `""` | lint 容器镜像 |
| `VERIFY_SCRIPT` | `""` | 自定义验证脚本 |
| `ACR_CREATE_REPO` | `true` | 是否自动创建 ACR 仓库 |
| `DINGTALK_WEBHOOK` | `""` | 钉钉告警 Webhook URL（TODO：规划中，尚未接入） |
| `DB_HOST` | `""` | 数据库地址（验证阶段可达性检查） |
| `DB_PORT` | `""` | 数据库端口 |
| `TRIVY_IMAGE` | `aquasec/trivy:0.55.0` | Trivy 扫描镜像 |
| `ARTIFACT_RETENTION` | `1 week` | Artifact 保留时间 |
| `DISK_CLEANUP_THRESHOLD` | `85` | 磁盘清理阈值（%） |
| `PIP_MIRROR_URL` | `https://pypi.tuna.tsinghua.edu.cn/simple` | pip 主镜像源 |
| `NPM_MIRROR_URL` | `https://registry.npmmirror.com` | npm 主镜像源 |
| `MAVEN_MIRROR_URL` | `https://maven.aliyun.com/repository/public` | Maven 主镜像源 |

### 已移除的变量

以下变量在当前版本已不再使用，可从配置中删除：

| 变量 | 说明 |
|------|------|
| `ENABLE_PRE_CHECK` | 网络预检查已移除 |
| `ENABLE_K8S_PRE_CHECK` | K8s 预检查已移除 |
| `ENABLE_SAST_SCAN` | SAST 扫描已合并到 security.yml |
| `ENABLE_DEP_SCAN` | 依赖扫描已合并到 security.yml |
| `ENABLE_CONTAINER_SCAN` | 容器扫描已合并到 security.yml |
| `ENABLE_JOB_SUMMARY` | Job 摘要锚点在 logging.yml 中定义，尚未接入 job |
| `ENABLE_PRE_FLIGHT_CHECK` | Docker 预检锚点在 fault-tolerance.yml 中定义，尚未接入 job |
| `DOCKER_TLS_CERTDIR` | Shell 执行器不再需要 |
| `CHECK_SCRIPT` | 已由 `LINT_COMMAND` 替代 |

## 方案一：Group 级变量（推荐）

在 GitLab 的 **Group → Settings → CI/CD → Variables** 中配置变量，组内所有项目自动继承。

### 适用场景
- 同一 group 下的多个项目共享相同的 ACR 账号和 K8s 集群
- 新项目零配置

### 操作步骤
1. 打开 Group 页面
2. 点击左侧 **Settings → CI/CD**
3. 展开 **Variables** 区域
4. 添加必需变量（见上方表格）

### 效果
- 该 group 下所有项目自动获得这些变量
- 新项目无需任何额外配置
- 修改变量值所有项目即时生效

## 方案二：Instance 级变量（需要管理员）

GitLab 管理员可以在 **Admin Area → Settings → CI/CD → Variables** 中配置实例级变量，全站所有项目生效。

### 推荐做法
- **实例级**：配置 `ACR_USERNAME`、`ACR_PASSWORD`
- **Group/项目级**：配置 `KUBECONFIG_TEST`、`KUBECONFIG_PROD`

## 方案三：API 自动化配置

使用 GitLab API 脚本批量创建变量，适合批量初始化。

### 为 Group 配置（一次配置，所有子项目继承）
```bash
GROUP_ID="<group_id>"
GITLAB_TOKEN="glpat-xxxxxxxxxxxxxxx"
GITLAB_URL="http://ai-gitlab.jia.com"

curl --request POST --header "PRIVATE-TOKEN: $GITLAB_TOKEN" \
  --header "Content-Type: application/json" \
  --data '{"key":"ACR_USERNAME","value":"jia_new","masked":false}' \
  "$GITLAB_URL/api/v4/groups/$GROUP_ID/variables"

curl --request POST --header "PRIVATE-TOKEN: $GITLAB_TOKEN" \
  --header "Content-Type: application/json" \
  --data '{"key":"ACR_PASSWORD","value":"your_acr_password","masked":true}' \
  "$GITLAB_URL/api/v4/groups/$GROUP_ID/variables"
```

## 最佳实践

1. **ACR 账号密码**：配置在**最高可用层级**的 Group 或 Instance 级，全局统一
2. **ALIYUN_AK/ALIYUN_AS**：配置在 Group 或 Instance 级，用于 ACR 仓库自动创建。`ACR_CREATE_REPO=false` 可关闭
3. **KUBECONFIG**：测试和生产用不同集群时，设置 `KUBECONFIG_TEST` 和 `KUBECONFIG_PROD`；如果只有一套集群，设置通用 `KUBECONFIG` 即可
4. **钉钉告警**：TODO — 尚未接入，规划中
5. **数据库验证**：设置 `DB_HOST` 和 `DB_PORT` 后，验证阶段会检查数据库可达性
6. **新项目零配置**：Group 级变量配好后，新项目只需 `.gitlab-ci.yml` 引用模板即可
7. **变量安全**：密码/密钥类变量务必勾选 **Masked**，避免泄露到 Job 日志

## 容错策略

### 重试策略

所有 Job 自动获得重试能力（max: 2）：

| 触发条件 |
|----------|
| runner_system_failure |
| stuck_or_timeout_failure |
| api_failure |
| unknown_failure |
| job_execution_timeout |
| scheduler_failure |

此外，docker login/push/ACR API 调用内置 for 循环重试（应用层），形成**双重保护**。

### 依赖源自动切换

当主镜像源不可用时，自动切换到备用源：

```
pip:  清华镜像 → pypi.org
npm:  npmmirror → registry.npmjs.org
maven: aliyun → maven central
```

### Docker 预检 + 磁盘清理（TODO）

`fault-tolerance.yml` 中已定义相关锚点，但尚未接入实际 job。后续可接入以增强容错能力。
