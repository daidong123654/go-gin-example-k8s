#!/bin/bash

# Go Gin Example 开发工具脚本
# 提供常用的开发和调试工具
# 使用方法: ./k8s-dev/scripts/dev-utils.sh [command]

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# 配置
NAMESPACE="go-gin-dev"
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

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# 检查应用健康状态
check_health() {
    log_step "检查应用健康状态..."
    
    # 检查Pod状态
    kubectl get pods -n $NAMESPACE -l app=$APP_NAME
    
    # 检查服务状态
    kubectl get svc -n $NAMESPACE
    
    # 健康检查
    if kubectl get pods -n $NAMESPACE -l app=$APP_NAME -o jsonpath='{.items[*].status.conditions[?(@.type=="Ready")].status}' | grep -q "True"; then
        log_info "应用运行正常"
        
        # 测试HTTP健康检查
        if kubectl port-forward -n $NAMESPACE service/go-gin-dev-service 8000:8000 &> /dev/null &
        then
            sleep 3
            if curl -s http://localhost:8000/health > /dev/null 2>&1; then
                log_info "HTTP健康检查通过"
            else
                log_warn "HTTP健康检查失败"
            fi
            pkill -f "kubectl port-forward" 2>/dev/null || true
        fi
    else
        log_error "应用未就绪"
    fi
}

# 查看资源使用情况
show_resources() {
    log_step "查看资源使用情况..."
    
    echo -e "\n${BLUE}=== Pod资源使用 ===${NC}"
    kubectl top pods -n $NAMESPACE
    
    echo -e "\n${BLUE}=== 节点资源使用 ===${NC}"
    kubectl top nodes
    
    echo -e "\n${BLUE}=== 详细资源信息 ===${NC}"
    kubectl describe pods -n $NAMESPACE -l app=$APP_NAME | grep -A 10 "Requests\|Limits"
}

# 数据库管理
db_management() {
    log_step "数据库管理工具..."
    
    echo "选择操作:"
    echo "1) 连接MySQL"
    echo "2) 查看数据库"
    echo "3) 执行SQL"
    echo "4) 备份数据库"
    echo "5) 恢复数据库"
    read -p "请选择 (1-5): " choice
    
    case $choice in
        1)
            log_info "连接MySQL..."
            kubectl exec -it deployment/mysql-dev -n $NAMESPACE -- mysql -u root -p
            ;;
        2)
            log_info "查看数据库..."
            kubectl exec -it deployment/mysql-dev -n $NAMESPACE -- mysql -u root -p -e "SHOW DATABASES;"
            ;;
        3)
            read -p "输入SQL语句: " sql
            kubectl exec -it deployment/mysql-dev -n $NAMESPACE -- mysql -u root -p -e "$sql"
            ;;
        4)
            log_info "备份数据库..."
            kubectl exec deployment/mysql-dev -n $NAMESPACE -- mysqldump -u root -p blog > backup-$(date +%Y%m%d-%H%M%S).sql
            log_info "备份完成: backup-$(date +%Y%m%d-%H%M%S).sql"
            ;;
        5)
            read -p "输入备份文件路径: " backup_file
            if [ -f "$backup_file" ]; then
                kubectl exec -i deployment/mysql-dev -n $NAMESPACE -- mysql -u root -p blog < "$backup_file"
                log_info "数据库恢复完成"
            else
                log_error "备份文件不存在: $backup_file"
            fi
            ;;
        *)
            log_error "无效选择"
            ;;
    esac
}

# Redis管理
redis_management() {
    log_step "Redis管理工具..."
    
    echo "选择操作:"
    echo "1) 连接Redis"
    echo "2) 查看所有键"
    echo "3) 清空数据库"
    echo "4) 查看内存使用"
    read -p "请选择 (1-4): " choice
    
    case $choice in
        1)
            log_info "连接Redis..."
            kubectl exec -it deployment/redis-dev -n $NAMESPACE -- redis-cli
            ;;
        2)
            log_info "查看所有键..."
            kubectl exec -it deployment/redis-dev -n $NAMESPACE -- redis-cli KEYS "*"
            ;;
        3)
            log_warn "清空Redis数据库..."
            kubectl exec -it deployment/redis-dev -n $NAMESPACE -- redis-cli FLUSHALL
            log_info "Redis数据库已清空"
            ;;
        4)
            log_info "查看内存使用..."
            kubectl exec -it deployment/redis-dev -n $NAMESPACE -- redis-cli INFO memory
            ;;
        *)
            log_error "无效选择"
            ;;
    esac
}

# 日志分析
analyze_logs() {
    log_step "日志分析工具..."
    
    echo "选择操作:"
    echo "1) 查看应用日志"
    echo "2) 查看错误日志"
    echo "3) 查看访问日志"
    echo "4) 实时日志监控"
    read -p "请选择 (1-4): " choice
    
    case $choice in
        1)
            log_info "查看应用日志..."
            kubectl logs deployment/go-gin-dev -n $NAMESPACE --tail=100
            ;;
        2)
            log_info "查看错误日志..."
            kubectl logs deployment/go-gin-dev -n $NAMESPACE | grep -i error
            ;;
        3)
            log_info "查看访问日志..."
            kubectl logs deployment/go-gin-dev -n $NAMESPACE | grep -E "(GET|POST|PUT|DELETE)"
            ;;
        4)
            log_info "实时日志监控..."
            kubectl logs -f deployment/go-gin-dev -n $NAMESPACE
            ;;
        *)
            log_error "无效选择"
            ;;
    esac
}

# 性能测试
performance_test() {
    log_step "性能测试工具..."
    
    echo "选择测试类型:"
    echo "1) HTTP压力测试"
    echo "2) 数据库连接测试"
    echo "3) 内存使用测试"
    echo "4) CPU使用测试"
    read -p "请选择 (1-4): " choice
    
    case $choice in
        1)
            log_info "HTTP压力测试..."
            if command -v ab &> /dev/null; then
                kubectl port-forward -n $NAMESPACE service/go-gin-dev-service 8000:8000 &> /dev/null &
                sleep 3
                ab -n 1000 -c 10 http://localhost:8000/health
                pkill -f "kubectl port-forward" 2>/dev/null || true
            else
                log_error "Apache Bench (ab) 未安装"
            fi
            ;;
        2)
            log_info "数据库连接测试..."
            kubectl exec -it deployment/go-gin-dev -n $NAMESPACE -- /bin/sh -c "
                for i in {1..10}; do
                    echo \"测试连接 \$i\"
                    mysql -h mysql-service -u root -p\$DB_PASSWORD -e 'SELECT 1;' || echo \"连接失败\"
                done
            "
            ;;
        3)
            log_info "内存使用测试..."
            kubectl exec -it deployment/go-gin-dev -n $NAMESPACE -- /bin/sh -c "
                echo \"应用内存使用:\"
                ps aux | grep go-gin-example
                echo \"系统内存:\"
                free -h
            "
            ;;
        4)
            log_info "CPU使用测试..."
            kubectl exec -it deployment/go-gin-dev -n $NAMESPACE -- /bin/sh -c "
                echo \"应用CPU使用:\"
                top -p \$(pgrep go-gin-example) -n 1
            "
            ;;
        *)
            log_error "无效选择"
            ;;
    esac
}

# 环境清理
cleanup_env() {
    log_step "环境清理工具..."
    
    echo "选择清理类型:"
    echo "1) 清理日志"
    echo "2) 清理临时文件"
    echo "3) 清理Docker缓存"
    echo "4) 完全重置环境"
    read -p "请选择 (1-4): " choice
    
    case $choice in
        1)
            log_info "清理应用日志..."
            kubectl exec -it deployment/go-gin-dev -n $NAMESPACE -- /bin/sh -c "rm -f /app/logs/*.log"
            log_info "日志清理完成"
            ;;
        2)
            log_info "清理临时文件..."
            kubectl exec -it deployment/go-gin-dev -n $NAMESPACE -- /bin/sh -c "rm -rf /tmp/*"
            log_info "临时文件清理完成"
            ;;
        3)
            log_info "清理Docker缓存..."
            docker system prune -f
            log_info "Docker缓存清理完成"
            ;;
        4)
            log_warn "完全重置环境..."
            kubectl delete namespace $NAMESPACE
            docker rmi go-gin-example:dev 2>/dev/null || true
            log_info "环境重置完成"
            ;;
        *)
            log_error "无效选择"
            ;;
    esac
}

# 显示帮助信息
show_help() {
    echo "Go Gin Example 开发工具脚本"
    echo ""
    echo "使用方法:"
    echo "  $0 [command]"
    echo ""
    echo "命令:"
    echo "  health        检查应用健康状态"
    echo "  resources     查看资源使用情况"
    echo "  db            数据库管理"
    echo "  redis         Redis管理"
    echo "  logs          日志分析"
    echo "  perf          性能测试"
    echo "  cleanup       环境清理"
    echo "  help          显示帮助"
    echo ""
    echo "示例:"
    echo "  $0 health      # 检查应用状态"
    echo "  $0 db          # 数据库管理"
    echo "  $0 logs        # 日志分析"
}

# 主函数
main() {
    local command=${1:-help}
    
    case $command in
        "health")
            check_health
            ;;
        "resources")
            show_resources
            ;;
        "db")
            db_management
            ;;
        "redis")
            redis_management
            ;;
        "logs")
            analyze_logs
            ;;
        "perf")
            performance_test
            ;;
        "cleanup")
            cleanup_env
            ;;
        "help"|"-h"|"--help")
            show_help
            ;;
        *)
            log_error "未知命令: $command"
            show_help
            exit 1
            ;;
    esac
}

# 执行主函数
main "$@"

