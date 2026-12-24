#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-help}"

case "$ACTION" in
    kill-api)
        echo "[CHAOS] killing api-service container...."
        docker kill api-service
        ;;
        stop-db)
        echo "[CHAOS] Stopping postgres container..."
        docker stop postgres
        ;;
    start-db)
        echo "[RECOVERY] Starting postgres container..."
        docker start postgres
        ;;
    cpu-stress)
        echo "[CHAOS] Running 60s CPU stress inside a temporary container..."
        docker run --rm --cpus="1.5" alpine:3.20 sh -c "timeout 60 sh -c 'while true; do :; done'"
        ;;
    *)
        echo "Usage: $0 {kill-api|stop-db|start-db|cpu-stress}"
        exit 1
        ;;
esac

