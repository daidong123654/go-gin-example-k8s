#!/bin/bash

# Go Gin Example 本地开发环境部署脚本
# 使用方法: ./k8s-dev/scripts/deploy.sh [action]
# 操作: deploy, undeploy, restart, status, logs, port-forward, shell

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 配置
NAMESPACE="go-gin-dev"
APP_NAME="go-gin-example"
IMAGE_NAME="go-gin-example:dev"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFESTS_DIR="$(dirname "$SCRIPT_DIR")/manifests"

# 日志函数
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# 检查kubectl是否可用
check_kubectl() {
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl 未安装或不在PATH中"
        exit 1
    fi
    
    if ! kubectl cluster-info &> /dev/null; then
        log_error "无法连接到Kubernetes集群"
        exit 1
    fi
    
    log_info "kubectl 检查通过"
}

# 检查Docker镜像是否存在
check_image() {
    if ! docker images | grep -q "go-gin-example.*dev"; then
        log_error "Docker镜像 go-gin-example:dev 不存在"
        log_info "请先运行: ./k8s-dev/scripts/build.sh"
        exit 1
    fi
    log_info "Docker镜像检查通过"
}

# 创建命名空间
create_namespace() {
    log_step "创建命名空间..."
    kubectl apply -f "$MANIFESTS_DIR/namespace.yaml"
    log_info "命名空间创建完成"
}

# 部署配置和密钥
deploy_config() {
    log_step "部署配置和密钥..."
    kubectl apply -f "$MANIFESTS_DIR/configmap.yaml"
    kubectl apply -f "$MANIFESTS_DIR/secret.yaml"
    log_info "配置部署完成"
}

# 部署依赖服务
deploy_dependencies() {
    log_step "部署MySQL..."
    kubectl apply -f "$MANIFESTS_DIR/mysql-deployment.yaml"
    
    log_step "部署Redis..."
    kubectl apply -f "$MANIFESTS_DIR/redis-deployment.yaml"
    
    # 等待依赖服务就绪
    log_info "等待MySQL就绪..."
    kubectl wait --for=condition=available --timeout=120s deployment/mysql-dev -n $NAMESPACE
    
    log_info "等待Redis就绪..."
    kubectl wait --for=condition=available --timeout=60s deployment/redis-dev -n $NAMESPACE
    
    log_info "依赖服务部署完成"
}

# 部署应用
deploy_app() {
    log_step "部署应用程序..."
    kubectl apply -f "$MANIFESTS_DIR/app-deployment.yaml"
    kubectl apply -f "$MANIFESTS_DIR/app-service.yaml"
    
    # 等待应用就绪
    log_info "等待应用就绪..."
    kubectl wait --for=condition=available --timeout=120s deployment/go-gin-dev -n $NAMESPACE
    
    log_info "应用部署完成"
}

# 完整部署
deploy_all() {
    log_info "开始完整部署..."
    
    check_kubectl
    check_image
    create_namespace
    deploy_config
    deploy_dependencies
    deploy_app
    
    log_info "部署完成！"
    show_status
}

# 卸载所有资源
undeploy_all() {
    log_warn "开始卸载所有资源..."
    
    kubectl delete -f "$MANIFESTS_DIR/app-service.yaml" --ignore-not-found=true
    kubectl delete -f "$MANIFESTS_DIR/app-deployment.yaml" --ignore-not-found=true
    kubectl delete -f "$MANIFESTS_DIR/redis-deployment.yaml" --ignore-not-found=true
    kubectl delete -f "$MANIFESTS_DIR/mysql-deployment.yaml" --ignore-not-found=true
    kubectl delete -f "$MANIFESTS_DIR/secret.yaml" --ignore-not-found=true
    kubectl delete -f "$MANIFESTS_DIR/configmap.yaml" --ignore-not-found=true
    kubectl delete -f "$MANIFESTS_DIR/namespace.yaml" --ignore-not-found=true
    
    log_info "卸载完成"
}

# 重启应用
restart_app() {
    log_info "重启应用..."
    kubectl rollout restart deployment/go-gin-dev -n $NAMESPACE
    kubectl wait --for=condition=available --timeout=120s deployment/go-gin-dev -n $NAMESPACE
    log_info "应用重启完成"
}

# 显示状态
show_status() {
    log_info "=== 应用状态 ==="
    
    echo -e "\n${BLUE}命名空间:${NC}"
    kubectl get namespace $NAMESPACE
    
    echo -e "\n${BLUE}Pods:${NC}"
    kubectl get pods -n $NAMESPACE
    
    echo -e "\n${BLUE}服务:${NC}"
    kubectl get svc -n $NAMESPACE
    
    echo -e "\n${BLUE}部署:${NC}"
    kubectl get deployment -n $NAMESPACE
    
    echo -e "\n${BLUE}应用健康检查:${NC}"
    kubectl get pods -n $NAMESPACE -l app=$APP_NAME -o jsonpath='{.items[*].status.conditions[?(@.type=="Ready")].status}'
    
    echo -e "\n${BLUE}访问信息:${NC}"
    echo "应用服务: kubectl port-forward -n $NAMESPACE service/go-gin-dev-service 8000:8000"
    echo "然后访问: http://localhost:8000"
}

# 查看日志
view_logs() {
    log_info "查看应用日志..."
    kubectl logs -f deployment/go-gin-dev -n $NAMESPACE
}

# 端口转发
port_forward() {
    log_info "启动端口转发..."
    log_info "应用将在 http://localhost:8000 可用"
    log_info "按 Ctrl+C 停止端口转发"
    kubectl port-forward -n $NAMESPACE service/go-gin-dev-service 8000:8000
}

# 进入容器
enter_shell() {
    log_info "进入应用容器..."
    kubectl exec -it deployment/go-gin-dev -n $NAMESPACE -- /bin/sh
}

# 显示帮助信息
show_help() {
    echo "Go Gin Example 本地开发环境部署脚本"
    echo ""
    echo "使用方法:"
    echo "  $0 [action]"
    echo ""
    echo "操作:"
    echo "  deploy       完整部署 (默认)"
    echo "  undeploy     卸载所有资源"
    echo "  restart      重启应用"
    echo "  status       显示状态"
    echo "  logs         查看日志"
    echo "  port-forward 端口转发"
    echo "  shell        进入容器"
    echo "  help         显示帮助"
    echo ""
    echo "示例:"
    echo "  $0 deploy        # 完整部署"
    echo "  $0 status        # 查看状态"
    echo "  $0 logs          # 查看日志"
    echo "  $0 port-forward  # 启动端口转发"
}

# 主函数
main() {
    local action=${1:-deploy}
    
    case $action in
        "deploy")
            deploy_all
            ;;
        "undeploy")
            check_kubectl
            undeploy_all
            ;;
        "restart")
            check_kubectl
            restart_app
            ;;
        "status")
            check_kubectl
            show_status
            ;;
        "logs")
            check_kubectl
            view_logs
            ;;
        "port-forward")
            check_kubectl
            port_forward
            ;;
        "shell")
            check_kubectl
            enter_shell
            ;;
        "help"|"-h"|"--help")
            show_help
            ;;
        *)
            log_error "未知操作: $action"
            show_help
            exit 1
            ;;
    esac
}

# 执行主函数
main "$@"

