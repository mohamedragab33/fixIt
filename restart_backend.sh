#!/usr/bin/env bash
# =============================================================
#  FixIt — Restart Backend
#
#  What this script does:
#    1. Gracefully stops the running backend (via saved PID,
#       then falls back to port 8080 scan).
#    2. Waits for the port to clear.
#    3. Delegates to start_backend.sh to rebuild and relaunch.
#
#  Does NOT touch:
#    - Docker volumes / database data
#    - The PostgreSQL container (start_backend.sh will ensure
#      it is running, but will never reset its data)
#    - The Flutter frontend
# =============================================================

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PID_FILE="$ROOT_DIR/.backend.pid"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo ""
echo "========================================"
echo "   FixIt — Backend Restart"
echo "========================================"

# ── 1. Stop the running backend ──
echo ""
echo "[1/2] Stopping backend..."

STOPPED=false

# Try PID file first (most reliable)
if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    if kill -0 "$PID" 2>/dev/null; then
        echo "      Sending SIGTERM to PID $PID..."
        kill "$PID" 2>/dev/null || true
        # Wait up to 10 s for graceful shutdown
        for i in $(seq 1 10); do
            if ! kill -0 "$PID" 2>/dev/null; then
                break
            fi
            sleep 1
        done
        # Force-kill if still alive
        if kill -0 "$PID" 2>/dev/null; then
            echo -e "      ${YELLOW}Still running — force killing...${NC}"
            kill -9 "$PID" 2>/dev/null || true
        fi
        echo -e "      ${GREEN}Process $PID stopped.${NC}"
        STOPPED=true
    else
        echo "      PID $PID in .backend.pid is not alive (already stopped)."
    fi
    rm -f "$PID_FILE"
fi

# Fallback: kill by port in case PID file was stale
PORT_PID=$(lsof -ti tcp:8080 2>/dev/null || true)
if [ -n "$PORT_PID" ]; then
    echo "      Killing remaining process on port 8080 (PID $PORT_PID)..."
    kill -9 "$PORT_PID" 2>/dev/null || true
    STOPPED=true
fi

if [ "$STOPPED" = false ]; then
    echo "      No running backend found — proceeding with fresh start."
fi

# Give the OS a moment to release the port
sleep 2

# ── 2. Start fresh ──
echo ""
echo "[2/2] Launching fresh instance..."
echo ""
exec "$ROOT_DIR/start_backend.sh"
