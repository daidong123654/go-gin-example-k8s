#!/bin/bash

# Minikube开发环境设置脚本
# 使用方法: ./k8s-dev/configs/minikube-setup.sh

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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

# 检查minikube是否安装
check_minikube() {
    if ! command -v minikube &> /dev/null; then
        log_error "minikube 未安装"
        log_info "请访问 https://minikube.sigs.k8s.io/docs/start/ 安装minikube"
        exit 1
    fi
    log_info "minikube 已安装"
}

# 检查Docker是否运行
check_docker() {
    if ! docker info &> /dev/null; then
        log_error "Docker 未运行，请启动Docker"
        exit 1
    fi
    log_info "Docker 运行正常"
}

# 启动minikube
start_minikube() {
    log_step "启动minikube集群..."
    
    # 检查是否已有集群运行
    if minikube status &> /dev/null; then
        log_info "minikube集群已在运行"
        return
    fi
    
    # 启动集群
    minikube start \
        --driver=docker \
        --memory=4096 \
        --cpus=2 \
        --disk-size=20g \
        --kubernetes-version=v1.28.0
    
    log_info "minikube集群启动完成"
}

# 启用插件
enable_addons() {
    log_step "启用minikube插件..."
    
    # 启用ingress插件
    minikube addons enable ingress
    
    # 启用metrics-server
    minikube addons enable metrics-server
    
    # 启用dashboard (可选)
    # minikube addons enable dashboard
    
    log_info "插件启用完成"
}

# 配置kubectl
configure_kubectl() {
    log_step "配置kubectl..."
    
    # 设置kubectl上下文
    kubectl config use-context minikube
    
    log_info "kubectl配置完成"
}

# 显示集群信息
show_cluster_info() {
    log_step "显示集群信息..."
    
    echo -e "\n${BLUE}=== 集群状态 ===${NC}"
    minikube status
    
    echo -e "\n${BLUE}=== 节点信息 ===${NC}"
    kubectl get nodes
    
    echo -e "\n${BLUE}=== 访问信息 ===${NC}"
    echo "集群IP: $(minikube ip)"
    echo "Dashboard: minikube dashboard"
    echo "Ingress: minikube addons list"
    
    echo -e "\n${BLUE}=== 下一步 ===${NC}"
    echo "1. 运行: ./k8s-dev/scripts/quick-start.sh"
    echo "2. 或手动构建: ./k8s-dev/scripts/build.sh"
    echo "3. 然后部署: ./k8s-dev/scripts/deploy.sh deploy"
}

# 主函数
main() {
    log_info "开始设置minikube开发环境..."
    
    check_minikube
    check_docker
    start_minikube
    enable_addons
    configure_kubectl
    show_cluster_info
    
    log_info "minikube开发环境设置完成！"
}

# 执行主函数
main

