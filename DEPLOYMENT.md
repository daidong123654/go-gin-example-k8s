# Go Gin Example - Docker + Kubernetes + GitLab CI/CD 部署指南

## 概述

本文档描述了如何使用 Docker、Kubernetes 和 GitLab CI/CD 来部署 Go Gin 示例应用程序。

## 架构图

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   GitLab CI/CD  │───▶│   Docker Hub    │───▶│   Kubernetes    │
│                 │    │   Registry      │    │   Cluster       │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                                      │
                                                      ▼
                                               ┌─────────────────┐
                                               │   Application   │
                                               │   Pods          │
                                               └─────────────────┘
                                                      │
                                                      ▼
                                               ┌─────────────────┐
                                               │   MySQL/Redis   │
                                               │   Services      │
                                               └─────────────────┘
```

## 目录结构

```
go-gin-example/
├── Dockerfile                 # 优化的多阶段Docker构建文件
├── .gitlab-ci.yml            # GitLab CI/CD配置
├── k8s/                      # Kubernetes部署清单
│   ├── namespace.yaml        # 命名空间
│   ├── configmap.yaml       # 配置映射
│   ├── secret.yaml          # 密钥
│   ├── deployment.yaml      # 应用部署
│   ├── service.yaml         # 服务
│   ├── ingress.yaml         # 入口
│   ├── mysql-deployment.yaml # MySQL部署
│   ├── redis-deployment.yaml # Redis部署
│   ├── hpa.yaml             # 水平Pod自动扩缩容
│   ├── monitoring.yaml      # 监控配置
│   └── logging.yaml         # 日志配置
└── DEPLOYMENT.md            # 本文档
```

## 前置要求

### 1. 开发环境
- Docker 20.10+
- kubectl 1.20+
- GitLab Runner (如果使用自托管)
- Go 1.21+

### 2. 生产环境
- Kubernetes 集群 1.20+
- 容器镜像仓库 (Docker Hub, GitLab Registry, 或私有仓库)
- Ingress Controller (如 Nginx Ingress)
- 持久化存储 (如 AWS EBS, GCE PD, 或本地存储)

## 部署步骤

### 1. 准备环境

#### 1.1 创建命名空间
```bash
kubectl apply -f k8s/namespace.yaml
```

#### 1.2 配置密钥
```bash
# 更新 k8s/secret.yaml 中的密码
# 使用 base64 编码密码
echo -n "your-db-password" | base64
echo -n "your-redis-password" | base64

# 应用密钥
kubectl apply -f k8s/secret.yaml
```

#### 1.3 配置镜像仓库密钥
```bash
# 创建Docker镜像仓库密钥
kubectl create secret docker-registry registry-secret \
  --docker-server=your-registry.com \
  --docker-username=your-username \
  --docker-password=your-password \
  --docker-email=your-email@example.com \
  --namespace=go-gin-example
```

### 2. 部署依赖服务

#### 2.1 部署MySQL
```bash
kubectl apply -f k8s/mysql-deployment.yaml
```

#### 2.2 部署Redis
```bash
kubectl apply -f k8s/redis-deployment.yaml
```

### 3. 部署应用程序

#### 3.1 应用配置
```bash
kubectl apply -f k8s/configmap.yaml
```

#### 3.2 部署应用
```bash
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl apply -f k8s/ingress.yaml
```

#### 3.3 验证部署
```bash
# 检查Pod状态
kubectl get pods -n go-gin-example

# 检查服务状态
kubectl get svc -n go-gin-example

# 检查部署状态
kubectl get deployment -n go-gin-example
```

### 4. 配置监控和日志

#### 4.1 部署监控
```bash
kubectl apply -f k8s/monitoring.yaml
```

#### 4.2 部署日志收集
```bash
kubectl apply -f k8s/logging.yaml
```

### 5. 配置GitLab CI/CD

#### 5.1 设置GitLab变量
在GitLab项目中设置以下CI/CD变量：

- `CI_REGISTRY_USER`: 镜像仓库用户名
- `CI_REGISTRY_PASSWORD`: 镜像仓库密码
- `KUBE_CONTEXT_DEV`: 开发环境Kubernetes上下文
- `KUBE_CONTEXT_PROD`: 生产环境Kubernetes上下文

#### 5.2 配置Kubernetes访问
```bash
# 在GitLab Runner上配置kubectl
kubectl config set-context dev --cluster=dev-cluster --user=dev-user
kubectl config set-context prod --cluster=prod-cluster --user=prod-user
```

## 配置说明

### 环境变量

| 变量名 | 描述 | 默认值 |
|--------|------|--------|
| `DB_PASSWORD` | 数据库密码 | - |
| `REDIS_PASSWORD` | Redis密码 | - |
| `RUN_MODE` | 运行模式 | release |

### 资源配置

#### 应用资源限制
- CPU请求: 100m
- CPU限制: 500m
- 内存请求: 128Mi
- 内存限制: 512Mi

#### 数据库资源限制
- CPU请求: 250m
- CPU限制: 500m
- 内存请求: 512Mi
- 内存限制: 1Gi

### 自动扩缩容配置

- 最小副本数: 2
- 最大副本数: 10
- CPU使用率阈值: 70%
- 内存使用率阈值: 80%

## 监控和日志

### 监控指标
- HTTP请求率
- 响应时间
- 错误率
- CPU和内存使用率

### 日志收集
- 使用Fluentd收集容器日志
- 存储到Elasticsearch
- 可通过Kibana查看

## 故障排除

### 常见问题

#### 1. Pod启动失败
```bash
# 查看Pod事件
kubectl describe pod <pod-name> -n go-gin-example

# 查看Pod日志
kubectl logs <pod-name> -n go-gin-example
```

#### 2. 服务无法访问
```bash
# 检查服务端点
kubectl get endpoints -n go-gin-example

# 检查Ingress状态
kubectl get ingress -n go-gin-example
```

#### 3. 数据库连接问题
```bash
# 检查数据库Pod状态
kubectl get pods -l app=mysql -n go-gin-example

# 查看数据库日志
kubectl logs -l app=mysql -n go-gin-example
```

### 常用命令

```bash
# 查看所有资源
kubectl get all -n go-gin-example

# 查看Pod详细信息
kubectl describe pod <pod-name> -n go-gin-example

# 进入Pod调试
kubectl exec -it <pod-name> -n go-gin-example -- /bin/sh

# 查看服务日志
kubectl logs -f deployment/go-gin-example -n go-gin-example

# 重启部署
kubectl rollout restart deployment/go-gin-example -n go-gin-example

# 回滚部署
kubectl rollout undo deployment/go-gin-example -n go-gin-example
```

## 安全最佳实践

1. **使用非root用户运行容器**
2. **定期更新基础镜像**
3. **使用网络策略限制Pod间通信**
4. **启用RBAC权限控制**
5. **使用Secrets管理敏感信息**
6. **定期进行安全扫描**

## 性能优化

1. **使用多阶段构建减小镜像大小**
2. **配置资源限制和请求**
3. **启用水平Pod自动扩缩容**
4. **使用持久化存储**
5. **配置缓存策略**

## 备份和恢复

### 数据库备份
```bash
# 创建数据库备份
kubectl exec -it <mysql-pod> -n go-gin-example -- mysqldump -u root -p blog > backup.sql
```

### 配置备份
```bash
# 备份Kubernetes配置
kubectl get all -n go-gin-example -o yaml > backup-config.yaml
```

## 更新和维护

### 应用更新
1. 推送代码到Git仓库
2. GitLab CI/CD自动构建镜像
3. 自动部署到开发环境
4. 手动触发生产环境部署

### 监控维护
- 定期检查监控指标
- 清理过期日志
- 更新监控配置
- 优化告警规则

## 联系和支持

如有问题，请参考：
- [Kubernetes官方文档](https://kubernetes.io/docs/)
- [Docker官方文档](https://docs.docker.com/)
- [GitLab CI/CD文档](https://docs.gitlab.com/ee/ci/)
