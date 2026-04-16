#!/bin/bash

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

MONGO_SERVICE_NAME="mongod"
MONGO_CONF="/etc/mongod.conf"
DOCKER_COMPOSE_FILE="$PROJECT_ROOT/docker-compose.yaml"

usage(){
  echo "Usage: $0 [start|stop|restart|status|allow_bridge|deny_bridge|set_bindip_open|set_bindip_local|backup|restore] [options]"
  echo "Examples:"
  echo "  $0 status"
  echo "  $0 allow_bridge"
  echo "  $0 set_bindip_open"
  echo "  $0 backup --out /home/FYP/backup/mongodb"
}

get_app_cid(){
  docker compose --env-file "$ENV_FILE" -f "$DOCKER_COMPOSE_FILE" ps -q app 2>/dev/null
}

test_connectivity_inside_app(){
  local cid="$1"
  if [ -z "$cid" ]; then
    log_warn "App container not found"
    return 1
  fi
  if docker exec "$cid" getent hosts host.docker.internal >/dev/null 2>&1; then
    log_info "DNS resolve host.docker.internal OK"
  else
    log_error "DNS resolve host.docker.internal FAILED"
  fi
  if docker exec "$cid" bash -lc 'echo > /dev/tcp/host.docker.internal/27017' >/dev/null 2>&1; then
    log_info "TCP to host.docker.internal:27017 OK"
  else
    log_error "TCP to host.docker.internal:27017 FAILED"
    return 1
  fi
}

ACTION="$1"
shift || true

case "$ACTION" in
  start)
    log_info "Starting mongod"
    dry_run_check "sudo systemctl start $MONGO_SERVICE_NAME"
    ;;
  stop)
    log_info "Stopping mongod"
    dry_run_check "sudo systemctl stop $MONGO_SERVICE_NAME"
    ;;
  restart)
    log_info "Restarting mongod"
    dry_run_check "sudo systemctl daemon-reload"
    dry_run_check "sudo systemctl restart $MONGO_SERVICE_NAME"
    ;;
  status)
    log_info "Checking mongod status"
    dry_run_check "sudo systemctl status $MONGO_SERVICE_NAME --no-pager"
    if command -v nc >/dev/null 2>&1; then
      if nc -z 127.0.0.1 27017; then
        log_info "Host localhost:27017 OPEN"
      else
        log_warn "Host localhost:27017 CLOSED"
      fi
    fi
    cid=$(get_app_cid)
    test_connectivity_inside_app "$cid" || true
    ;;
  allow_bridge)
    log_info "Allowing Docker bridge network to access 27017"
    dry_run_check "sudo ufw allow proto tcp from 172.17.0.0/16 to any port 27017"
    ;;
  deny_bridge)
    log_info "Denying Docker bridge network to access 27017"
    dry_run_check "sudo ufw delete allow proto tcp from 172.17.0.0/16 to any port 27017"
    ;;
  set_bindip_open)
    log_info "Setting mongod bindIp to 0.0.0.0"
    dry_run_check "sudo cp -a $MONGO_CONF $MONGO_CONF.bak_$(date +%Y%m%d_%H%M%S)"
    dry_run_check "sudo sed -i 's/^\s*bindIp:.*/  bindIp: 0.0.0.0/' $MONGO_CONF"
    dry_run_check "sudo systemctl restart $MONGO_SERVICE_NAME"
    ;;
  set_bindip_local)
    log_info "Setting mongod bindIp to 127.0.0.1"
    dry_run_check "sudo cp -a $MONGO_CONF $MONGO_CONF.bak_$(date +%Y%m%d_%H%M%S)"
    dry_run_check "sudo sed -i 's/^\s*bindIp:.*/  bindIp: 127.0.0.1/' $MONGO_CONF"
    dry_run_check "sudo systemctl restart $MONGO_SERVICE_NAME"
    ;;
  backup)
    OUT_DIR=""
    while [ $# -gt 0 ]; do
      case "$1" in
        --out) OUT_DIR="$2"; shift 2;;
        *) shift;;
      esac
    done
    OUT_DIR=${OUT_DIR:-/home/FYP/backup/mongodb}
    mkdir -p "$OUT_DIR"
    if command -v mongodump >/dev/null 2>&1; then
      FILE="$OUT_DIR/backup_$(date +%Y%m%d_%H%M%S).gz"
      log_info "Backing up to $FILE"
      dry_run_check "mongodump --archive=$FILE --gzip"
    else
      log_error "mongodump not found"
      exit 1
    fi
    ;;
  restore)
    IN_FILE=""
    while [ $# -gt 0 ]; do
      case "$1" in
        --file) IN_FILE="$2"; shift 2;;
        *) shift;;
      esac
    done
    if [ -z "$IN_FILE" ]; then
      log_error "Missing --file"
      exit 1
    fi
    if command -v mongorestore >/dev/null 2>&1; then
      log_info "Restoring from $IN_FILE"
      dry_run_check "mongorestore --archive=$IN_FILE --gzip"
    else
      log_error "mongorestore not found"
      exit 1
    fi
    ;;
  *)
    usage
    exit 1
    ;;
esac

