#!/bin/bash

# Go Gin Example 部署脚本
# 使用方法: ./scripts/deploy.sh [environment] [action]
# 环境: dev, prod
# 操作: deploy, rollback, status, logs

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 默认值
ENVIRONMENT=${1:-dev}
ACTION=${2:-deploy}
NAMESPACE="go-gin-example"
APP_NAME="go-gin-example"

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

# 检查命名空间是否存在
check_namespace() {
    if ! kubectl get namespace $NAMESPACE &> /dev/null; then
        log_warn "命名空间 $NAMESPACE 不存在，正在创建..."
        kubectl apply -f k8s/namespace.yaml
    fi
    log_info "命名空间检查完成"
}

# 部署应用
deploy_app() {
    log_info "开始部署应用到 $ENVIRONMENT 环境..."
    
    # 应用基础配置
    kubectl apply -f k8s/configmap.yaml
    kubectl apply -f k8s/secret.yaml
    
    # 部署依赖服务
    if [ "$ENVIRONMENT" = "prod" ]; then
        log_info "部署MySQL..."
        kubectl apply -f k8s/mysql-deployment.yaml
        
        log_info "部署Redis..."
        kubectl apply -f k8s/redis-deployment.yaml
        
        # 等待数据库就绪
        log_info "等待数据库服务就绪..."
        kubectl wait --for=condition=available --timeout=300s deployment/mysql -n $NAMESPACE
        kubectl wait --for=condition=available --timeout=300s deployment/redis -n $NAMESPACE
    fi
    
    # 部署应用
    log_info "部署应用程序..."
    kubectl apply -f k8s/deployment.yaml
    kubectl apply -f k8s/service.yaml
    kubectl apply -f k8s/ingress.yaml
    
    # 等待部署完成
    log_info "等待应用部署完成..."
    kubectl wait --for=condition=available --timeout=300s deployment/$APP_NAME -n $NAMESPACE
    
    log_info "部署完成！"
}

# 回滚应用
rollback_app() {
    log_info "开始回滚应用..."
    
    kubectl rollout undo deployment/$APP_NAME -n $NAMESPACE
    
    log_info "等待回滚完成..."
    kubectl wait --for=condition=available --timeout=300s deployment/$APP_NAME -n $NAMESPACE
    
    log_info "回滚完成！"
}

# 检查应用状态
check_status() {
    log_info "检查应用状态..."
    
    echo "=== Pods ==="
    kubectl get pods -n $NAMESPACE -l app=$APP_NAME
    
    echo -e "\n=== Services ==="
    kubectl get svc -n $NAMESPACE
    
    echo -e "\n=== Deployments ==="
    kubectl get deployment -n $NAMESPACE
    
    echo -e "\n=== Ingress ==="
    kubectl get ingress -n $NAMESPACE
    
    echo -e "\n=== 应用健康检查 ==="
    kubectl get pods -n $NAMESPACE -l app=$APP_NAME -o jsonpath='{.items[*].status.conditions[?(@.type=="Ready")].status}'
}

# 查看应用日志
view_logs() {
    log_info "查看应用日志..."
    
    kubectl logs -f deployment/$APP_NAME -n $NAMESPACE
}

# 清理资源
cleanup() {
    log_warn "清理所有资源..."
    
    kubectl delete -f k8s/ingress.yaml --ignore-not-found=true
    kubectl delete -f k8s/service.yaml --ignore-not-found=true
    kubectl delete -f k8s/deployment.yaml --ignore-not-found=true
    
    if [ "$ENVIRONMENT" = "prod" ]; then
        kubectl delete -f k8s/redis-deployment.yaml --ignore-not-found=true
        kubectl delete -f k8s/mysql-deployment.yaml --ignore-not-found=true
    fi
    
    kubectl delete -f k8s/secret.yaml --ignore-not-found=true
    kubectl delete -f k8s/configmap.yaml --ignore-not-found=true
    kubectl delete -f k8s/namespace.yaml --ignore-not-found=true
    
    log_info "清理完成"
}

# 显示帮助信息
show_help() {
    echo "Go Gin Example 部署脚本"
    echo ""
    echo "使用方法:"
    echo "  $0 [environment] [action]"
    echo ""
    echo "参数:"
    echo "  environment  部署环境 (dev|prod) [默认: dev]"
    echo "  action       操作类型 (deploy|rollback|status|logs|cleanup) [默认: deploy]"
    echo ""
    echo "示例:"
    echo "  $0 dev deploy      # 部署到开发环境"
    echo "  $0 prod deploy      # 部署到生产环境"
    echo "  $0 dev rollback     # 回滚开发环境"
    echo "  $0 prod status      # 检查生产环境状态"
    echo "  $0 dev logs         # 查看开发环境日志"
    echo "  $0 dev cleanup      # 清理开发环境"
}

# 主函数
main() {
    case $ACTION in
        "deploy")
            check_kubectl
            check_namespace
            deploy_app
            ;;
        "rollback")
            check_kubectl
            rollback_app
            ;;
        "status")
            check_kubectl
            check_status
            ;;
        "logs")
            check_kubectl
            view_logs
            ;;
        "cleanup")
            check_kubectl
            cleanup
            ;;
        "help"|"-h"|"--help")
            show_help
            ;;
        *)
            log_error "未知操作: $ACTION"
            show_help
            exit 1
            ;;
    esac
}

# 执行主函数
main
