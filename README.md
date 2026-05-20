# ci-template - GitLab CI/CD 模板仓库

一套可复用的 GitLab CI/CD 模板，支持完整 10-stage 流水线。

## 特性

- **10 个 Stage 完整流水线**：Lint → 测试 → 安全扫描 → 构建 → 测试环境部署 → 验证 → 人工审核 → 生产部署 → 验证 → 回滚
- **一键 include**：新项目只需一行引用即可获得完整流水线
- **Docker 执行器**：Runner 标签 `git-runner-docker`，通过 Docker 容器执行
- **变量驱动**：通过少量变量定义即可适配不同项目
- **镜像推送到阿里云 ACR**：构建后自动推送至阿里云容器镜像服务，tag 使用 `$CI_COMMIT_SHA`
- **K8s 部署集成**：支持 deployment / service / configmap / ingress 自动部署
- **kubeconfig 自动检测**：自动处理 base64 编码或明文 kubeconfig
- **pip 缓存优化**：同分支多次运行复用 pip 缓存，减少安装耗时
- **钉钉告警集成**：TODO — 规划中，部署失败时自动发送钉钉通知

## 快速开始

### 新项目最小配置

在你的项目根目录创建 `.gitlab-ci.yml`：

```yaml
include:
  - project: 'shanke/ci-template'
    ref: main
    file: '/lib/full-pipeline.yml'

variables:
  K8S_SERVICE: "my-api"
  HEALTH_CHECK_PATH: "/api/v1/health"
  K8S_TEST_NAMESPACE: "my-api-test"
  K8S_PROD_NAMESPACE: "my-api-prod"
```

## 变量配置

详见 [VARIABLE_GUIDE.md](VARIABLE_GUIDE.md)。

### 项目必需变量

在项目 CI/CD Settings 或 `.gitlab-ci.yml` 中配置：

| 变量 | 说明 |
|------|------|
| `ACR_USERNAME` | 阿里云 ACR 用户名 |
| `ACR_PASSWORD` | 阿里云 ACR 密码（Masked） |
| `KUBECONFIG_TEST` | 测试环境 K8s 配置（base64 或明文） |
| `KUBECONFIG_PROD` | 生产环境 K8s 配置（base64 或明文） |

### 常用可选变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `TEST_COMMAND` | `python -m pytest tests/ -v --tb=short` | 测试命令 |
| `ENABLE_COVERAGE` | `false` | 是否生成覆盖率报告 |
| `DINGTALK_WEBHOOK` | `""` | 钉钉告警 Webhook（TODO：规划中，尚未接入） |
| `DB_HOST` / `DB_PORT` | `""` | 数据库地址（验证阶段可达性检查） |
| `ACR_CREATE_REPO` | `true` | 是否自动创建 ACR 仓库 |

## 分支策略

| 分支/标签 | 执行的 Stage | 审核要求 |
|-----------|-------------|----------|
| `dev` / `test` | lint → test → build → deploy-test → verify-test | 自动 |
| `main` | 全部 10 个 Stage（manual-gate 需人工审批） | 人工审核 |
| `v*` tag | 全部 10 个 Stage（manual-gate 需人工审批） | 人工审核 + 版本标签 |

> security_scan 仅在 main 分支自动执行，其他分支需手动触发。

## 流水线流程

```
lint → test → security → build → deploy-test → verify-test → manual-gate → deploy-prod → verify-prod → rollback
```

- **dev/test 分支**：执行到 verify-test 为止，全自动
- **main/v* 分支**：经过 manual-gate 人工审批后继续 deploy-prod → verify-prod
- **rollback**：随时手动触发，一键回滚到上一版本

## 目录结构

```
ci-template/
├── lib/                          # GitLab CI 模板
│   ├── base.yml                  # 基础配置：stages、variables、公共脚本
│   ├── fault-tolerance.yml       # 容错策略：预检、磁盘清理、网络检查
│   ├── lint.yml                  # Stage 1: 代码检查（自动检测项目类型）
│   ├── test.yml                  # Stage 2: 单元测试（带 pip 缓存）
│   ├── security.yml              # Stage 3: 安全扫描（Trivy + 依赖审计）
│   ├── build.yml                 # Stage 4: 镜像构建（docker:27.0 + ACR 推送）
│   ├── deploy-test.yml           # Stage 5: 测试环境部署（K8s）
│   ├── verify-test.yml           # Stage 6: 测试环境验证
│   ├── manual-gate.yml           # Stage 7: 人工审核
│   ├── deploy-prod.yml           # Stage 8: 生产环境部署（K8s）
│   ├── verify-prod.yml           # Stage 9: 生产环境验证
│   ├── rollback.yml              # Stage 10: 一键回滚
│   └── full-pipeline.yml         # 聚合所有模板
├── k8s/                          # K8s 清单模板（供子项目使用）
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── configmap.yaml
│   └── ingress.yaml
├── scripts/                      # 辅助脚本
│   ├── render-k8s.sh             # K8s 模板渲染
│   └── kubeconfig-setup.sh       # Kubeconfig 初始化
├── VARIABLE_GUIDE.md             # 变量配置完整指南
├── CLAUDE.md                     # AI 协作指南
└── README.md
```

## 技术细节

### kubeconfig 处理

所有使用 kubectl 的 job 会自动检测 kubeconfig 格式：
1. 尝试 base64 解码到临时文件
2. 校验前 5 行是否包含 `apiVersion` / `kind` / `clusters` 等关键字
3. 校验通过则使用解码后的内容，否则回退到原始明文

### Docker 构建

- 使用 `docker:27.0` 镜像，通过 Runner 挂载的 Docker socket 构建
- ACR 登录内置重试机制
- 支持自动创建 ACR 仓库（需要 `ALIYUN_AK` / `ALIYUN_AS`）

### 容错策略（TODO）

`fault-tolerance.yml` 中定义了 Docker 预检、磁盘清理、网络检查、依赖源切换等锚点，但尚未接入实际 job。所有 job 已通过 `retry` 字段获得基础重试能力（max: 2）。

### 测试优化

- `PIP_CACHE_DIR` + GitLab CI `cache` 持久化 pip 缓存
- 优先使用清华源（`pypi.tuna.tsinghua.edu.cn`），失败后回退官方
