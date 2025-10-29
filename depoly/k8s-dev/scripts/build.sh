#!/bin/bash

# Go Gin Example 本地开发环境构建脚本
# 使用方法: ./k8s-dev/scripts/build.sh

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 配置
IMAGE_NAME="go-gin-example"
IMAGE_TAG="dev"
NAMESPACE="go-gin-dev"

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

# 检查Docker是否运行
check_docker() {
    if ! docker info &> /dev/null; then
        log_error "Docker 未运行，请启动Docker"
        exit 1
    fi
    log_info "Docker 检查通过"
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

# 构建Docker镜像
build_image() {
    log_step "构建Docker镜像..."
    
    # 构建镜像
    docker build -t ${IMAGE_NAME}:${IMAGE_TAG} .
    
    # 验证镜像
    if docker images | grep -q "${IMAGE_NAME}.*${IMAGE_TAG}"; then
        log_info "镜像构建成功: ${IMAGE_NAME}:${IMAGE_TAG}"
    else
        log_error "镜像构建失败"
        exit 1
    fi
}

# 清理旧镜像
cleanup_old_images() {
    log_step "清理旧镜像..."
    
    # 删除旧的开发镜像
    docker images | grep "${IMAGE_NAME}" | grep -v "${IMAGE_TAG}" | awk '{print $3}' | xargs -r docker rmi -f
    
    log_info "旧镜像清理完成"
}

# 显示镜像信息
show_image_info() {
    log_info "镜像信息:"
    docker images | grep "${IMAGE_NAME}"
    
    log_info "镜像大小:"
    docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}" | grep "${IMAGE_NAME}"
}

# 主函数
main() {
    log_info "开始构建Go Gin Example开发环境镜像..."
    
    check_docker
    check_kubectl
    cleanup_old_images
    build_image
    show_image_info
    
    log_info "构建完成！"
    log_info "下一步: 运行 ./k8s-dev/scripts/deploy.sh 部署到Kubernetes"
}

# 执行主函数
main

