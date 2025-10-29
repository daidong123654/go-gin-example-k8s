#!/bin/bash

# Go Gin Example 快速启动脚本
# 一键构建、部署和启动本地开发环境
# 使用方法: ./k8s-dev/scripts/quick-start.sh

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# 配置
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"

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

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_banner() {
    echo -e "${PURPLE}"
    echo "=========================================="
    echo "  Go Gin Example 快速启动"
    echo "  本地开发环境一键部署"
    echo "=========================================="
    echo -e "${NC}"
}

# 检查前置条件
check_prerequisites() {
    log_step "检查前置条件..."
    
    # 检查Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker 未安装"
        exit 1
    fi
    
    if ! docker info &> /dev/null; then
        log_error "Docker 未运行，请启动Docker"
        exit 1
    fi
    
    # 检查kubectl
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl 未安装"
        exit 1
    fi
    
    if ! kubectl cluster-info &> /dev/null; then
        log_error "无法连接到Kubernetes集群"
        log_info "请确保Kubernetes集群正在运行"
        exit 1
    fi
    
    # 检查Go
    if ! command -v go &> /dev/null; then
        log_error "Go 未安装"
        exit 1
    fi
    
    log_success "前置条件检查通过"
}

# 构建镜像
build_image() {
    log_step "构建Docker镜像..."
    cd "$PROJECT_ROOT"
    ./k8s-dev/scripts/build.sh
    log_success "镜像构建完成"
}

# 部署应用
deploy_app() {
    log_step "部署应用到Kubernetes..."
    cd "$PROJECT_ROOT"
    ./k8s-dev/scripts/deploy.sh deploy
    log_success "应用部署完成"
}

# 等待服务就绪
wait_for_services() {
    log_step "等待服务就绪..."
    
    # 等待MySQL
    log_info "等待MySQL服务..."
    kubectl wait --for=condition=available --timeout=120s deployment/mysql-dev -n go-gin-dev
    
    # 等待Redis
    log_info "等待Redis服务..."
    kubectl wait --for=condition=available --timeout=60s deployment/redis-dev -n go-gin-dev
    
    # 等待应用
    log_info "等待应用服务..."
    kubectl wait --for=condition=available --timeout=120s deployment/go-gin-dev -n go-gin-dev
    
    log_success "所有服务已就绪"
}

# 显示访问信息
show_access_info() {
    log_step "显示访问信息..."
    
    echo -e "\n${BLUE}=== 访问信息 ===${NC}"
    echo "应用地址: http://localhost:8000"
    echo "健康检查: http://localhost:8000/health"
    echo "API文档: http://localhost:8000/swagger/index.html"
    
    echo -e "\n${BLUE}=== 管理命令 ===${NC}"
    echo "查看状态: ./k8s-dev/scripts/deploy.sh status"
    echo "查看日志: ./k8s-dev/scripts/deploy.sh logs"
    echo "进入容器: ./k8s-dev/scripts/deploy.sh shell"
    echo "停止服务: ./k8s-dev/scripts/deploy.sh undeploy"
    
    echo -e "\n${BLUE}=== 端口转发 ===${NC}"
    echo "启动端口转发: ./k8s-dev/scripts/deploy.sh port-forward"
    echo "或者手动执行: kubectl port-forward -n go-gin-dev service/go-gin-dev-service 8000:8000"
}

# 启动端口转发
start_port_forward() {
    log_step "启动端口转发..."
    log_info "应用将在 http://localhost:8000 可用"
    log_info "按 Ctrl+C 停止端口转发"
    
    # 在后台启动端口转发
    kubectl port-forward -n go-gin-dev service/go-gin-dev-service 8000:8000 &
    PORT_FORWARD_PID=$!
    
    # 等待一下让端口转发启动
    sleep 3
    
    # 检查端口转发是否成功
    if curl -s http://localhost:8000/health > /dev/null 2>&1; then
        log_success "端口转发启动成功！"
        log_info "应用已可用: http://localhost:8000"
    else
        log_warn "端口转发可能未完全启动，请稍等片刻"
    fi
    
    # 等待用户中断
    trap "kill $PORT_FORWARD_PID 2>/dev/null; exit 0" INT
    wait $PORT_FORWARD_PID
}

# 主函数
main() {
    log_banner
    
    # 检查前置条件
    check_prerequisites
    
    # 构建镜像
    build_image
    
    # 部署应用
    deploy_app
    
    # 等待服务就绪
    wait_for_services
    
    # 显示访问信息
    show_access_info
    
    # 询问是否启动端口转发
    echo -e "\n${YELLOW}是否启动端口转发？(y/n):${NC}"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        start_port_forward
    else
        log_info "请手动运行端口转发命令来访问应用"
    fi
}

# 执行主函数
main

