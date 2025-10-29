# Go Gin Example - 本地Kubernetes开发环境

## 概述

本目录包含了在本地Kubernetes环境中部署和测试Go Gin示例应用程序的所有配置文件和脚本。这个开发环境专门为本地开发、测试和调试而设计。

## 目录结构

```
k8s-dev/
├── README.md                    # 本文档
├── scripts/                     # 部署脚本
│   ├── build.sh                # 构建Docker镜像
│   ├── deploy.sh               # 部署管理脚本
│   └── quick-start.sh          # 一键启动脚本
├── manifests/                   # Kubernetes清单文件
│   ├── namespace.yaml          # 命名空间
│   ├── configmap.yaml          # 配置映射
│   ├── secret.yaml             # 密钥
│   ├── mysql-deployment.yaml   # MySQL部署
│   ├── redis-deployment.yaml   # Redis部署
│   ├── app-deployment.yaml     # 应用部署
│   ├── app-service.yaml        # 应用服务
│   └── port-forward.yaml       # 端口转发配置
└── configs/                     # 配置文件目录
```

## 前置要求

### 必需软件
- **Docker** 20.10+ - 用于构建和运行容器
- **kubectl** 1.20+ - Kubernetes命令行工具
- **Go** 1.21+ - 用于编译应用程序
- **Kubernetes集群** - 本地集群如minikube、kind、k3s等

### 推荐的本地Kubernetes解决方案

#### 1. Minikube (推荐)
```bash
# 安装minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-darwin-amd64
sudo install minikube-darwin-amd64 /usr/local/bin/minikube

# 启动minikube
minikube start --driver=docker --memory=4096 --cpus=2

# 启用ingress插件
minikube addons enable ingress
```

#### 2. Kind (轻量级)
```bash
# 安装kind
brew install kind

# 创建集群
kind create cluster --name go-gin-dev --config kind-config.yaml
```

#### 3. K3s (轻量级)
```bash
# 安装k3s
curl -sfL https://get.k3s.io | sh -

# 配置kubectl
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
```

## 快速开始

### 一键启动 (推荐)

```bash
# 运行一键启动脚本
./k8s-dev/scripts/quick-start.sh
```

这个脚本会自动：
1. 检查前置条件
2. 构建Docker镜像
3. 部署到Kubernetes
4. 启动端口转发
5. 显示访问信息

### 手动部署

#### 1. 构建镜像
```bash
./k8s-dev/scripts/build.sh
```

#### 2. 部署应用
```bash
./k8s-dev/scripts/deploy.sh deploy
```

#### 3. 启动端口转发
```bash
./k8s-dev/scripts/deploy.sh port-forward
```

#### 4. 访问应用
打开浏览器访问: http://localhost:8000

## 脚本说明

### build.sh - 构建脚本
构建开发环境的Docker镜像。

```bash
./k8s-dev/scripts/build.sh
```

功能：
- 检查Docker和kubectl
- 构建Docker镜像 (go-gin-example:dev)
- 清理旧镜像
- 显示镜像信息

### deploy.sh - 部署脚本
管理Kubernetes部署的完整生命周期。

```bash
./k8s-dev/scripts/deploy.sh [action]
```

支持的操作：
- `deploy` - 完整部署 (默认)
- `undeploy` - 卸载所有资源
- `restart` - 重启应用
- `status` - 显示状态
- `logs` - 查看日志
- `port-forward` - 端口转发
- `shell` - 进入容器

### quick-start.sh - 快速启动
一键完成构建、部署和启动。

```bash
./k8s-dev/scripts/quick-start.sh
```

## 配置说明

### 环境变量

| 变量名 | 描述 | 默认值 |
|--------|------|--------|
| `RUN_MODE` | 运行模式 | debug |
| `HTTP_PORT` | HTTP端口 | 8000 |
| `DB_HOST` | 数据库主机 | mysql-service |
| `DB_PORT` | 数据库端口 | 3306 |
| `REDIS_HOST` | Redis主机 | redis-service |
| `REDIS_PORT` | Redis端口 | 6379 |
| `LOG_LEVEL` | 日志级别 | debug |
| `DEBUG` | 调试模式 | true |

### 资源配置

#### 应用资源
- CPU请求: 100m
- CPU限制: 200m
- 内存请求: 128Mi
- 内存限制: 256Mi

#### MySQL资源
- CPU请求: 100m
- CPU限制: 200m
- 内存请求: 256Mi
- 内存限制: 512Mi

#### Redis资源
- CPU请求: 50m
- CPU限制: 100m
- 内存请求: 64Mi
- 内存限制: 128Mi

## 访问应用

### 端口转发方式 (推荐)
```bash
# 启动端口转发
kubectl port-forward -n go-gin-dev service/go-gin-dev-service 8000:8000

# 访问应用
curl http://localhost:8000/health
```

### NodePort方式
```bash
# 应用NodePort服务
kubectl apply -f k8s-dev/manifests/port-forward.yaml

# 访问应用 (如果使用minikube)
minikube service go-gin-dev-nodeport -n go-gin-dev
```

## 开发工作流

### 1. 代码修改
```bash
# 修改代码后重新构建
./k8s-dev/scripts/build.sh

# 重启应用
./k8s-dev/scripts/deploy.sh restart
```

### 2. 查看日志
```bash
# 查看应用日志
./k8s-dev/scripts/deploy.sh logs

# 或者直接使用kubectl
kubectl logs -f deployment/go-gin-dev -n go-gin-dev
```

### 3. 调试应用
```bash
# 进入容器
./k8s-dev/scripts/deploy.sh shell

# 或者直接使用kubectl
kubectl exec -it deployment/go-gin-dev -n go-gin-dev -- /bin/sh
```

### 4. 检查状态
```bash
# 查看所有资源状态
./k8s-dev/scripts/deploy.sh status

# 查看Pod详细信息
kubectl describe pod -l app=go-gin-example -n go-gin-dev
```

## 故障排除

### 常见问题

#### 1. Pod启动失败
```bash
# 查看Pod事件
kubectl describe pod -l app=go-gin-example -n go-gin-dev

# 查看Pod日志
kubectl logs -l app=go-gin-example -n go-gin-dev
```

#### 2. 数据库连接失败
```bash
# 检查MySQL状态
kubectl get pods -l app=mysql -n go-gin-dev

# 查看MySQL日志
kubectl logs -l app=mysql -n go-gin-dev

# 测试数据库连接
kubectl exec -it deployment/mysql-dev -n go-gin-dev -- mysql -u root -p
```

#### 3. 端口转发失败
```bash
# 检查服务状态
kubectl get svc -n go-gin-dev

# 检查端口是否被占用
lsof -i :8000

# 使用不同的端口
kubectl port-forward -n go-gin-dev service/go-gin-dev-service 8080:8000
```

#### 4. 镜像构建失败
```bash
# 检查Docker状态
docker info

# 清理Docker缓存
docker system prune -f

# 重新构建
./k8s-dev/scripts/build.sh
```

### 调试命令

```bash
# 查看所有资源
kubectl get all -n go-gin-dev

# 查看事件
kubectl get events -n go-gin-dev --sort-by='.lastTimestamp'

# 查看配置
kubectl get configmap -n go-gin-dev -o yaml
kubectl get secret -n go-gin-dev -o yaml

# 查看网络
kubectl get networkpolicies -n go-gin-dev
```

## 清理环境

### 完全清理
```bash
# 卸载所有资源
./k8s-dev/scripts/deploy.sh undeploy

# 删除镜像
docker rmi go-gin-example:dev

# 清理Docker
docker system prune -f
```

### 部分清理
```bash
# 只删除应用
kubectl delete deployment go-gin-dev -n go-gin-dev

# 只删除服务
kubectl delete service go-gin-dev-service -n go-gin-dev
```

## 性能优化

### 1. 资源优化
- 根据实际使用情况调整CPU和内存限制
- 使用本地存储提高数据库性能
- 配置适当的健康检查间隔

### 2. 网络优化
- 使用ClusterIP服务减少网络开销
- 配置适当的超时时间
- 启用连接池

### 3. 存储优化
- 使用SSD存储
- 配置适当的存储大小
- 启用数据压缩

## 安全注意事项

1. **密钥管理**: 生产环境请使用更安全的密钥管理方案
2. **网络隔离**: 配置NetworkPolicy限制Pod间通信
3. **镜像安全**: 定期更新基础镜像，扫描安全漏洞
4. **访问控制**: 配置RBAC权限控制
5. **日志安全**: 避免在日志中输出敏感信息

## 扩展功能

### 1. 添加监控
```bash
# 部署Prometheus
kubectl apply -f monitoring/prometheus.yaml

# 部署Grafana
kubectl apply -f monitoring/grafana.yaml
```

### 2. 添加日志收集
```bash
# 部署ELK栈
kubectl apply -f logging/elasticsearch.yaml
kubectl apply -f logging/kibana.yaml
kubectl apply -f logging/fluentd.yaml
```

### 3. 添加CI/CD
```bash
# 配置GitLab CI/CD
# 或使用Jenkins、GitHub Actions等
```

## 联系和支持

如有问题，请参考：
- [Kubernetes官方文档](https://kubernetes.io/docs/)
- [Docker官方文档](https://docs.docker.com/)
- [Go官方文档](https://golang.org/doc/)
- [Gin框架文档](https://gin-gonic.com/docs/)

## 更新日志

- **v1.0.0** - 初始版本，支持基本的本地开发环境
- 支持Docker镜像构建
- 支持Kubernetes部署
- 支持端口转发访问
- 支持日志查看和调试

