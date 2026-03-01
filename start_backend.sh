#!/usr/bin/env bash
# =============================================================
#  FixIt — Start Backend
#
#  What this script does:
#    1. Ensures the PostgreSQL container is running (never resets data).
#    2. Waits until the DB is healthy.
#    3. Kills any stale process already on port 8080.
#    4. Builds the Spring Boot jar (tests skipped for speed).
#    5. Starts the backend in the background.
#    6. Writes the PID to .backend.pid for the restart script.
#
#  Does NOT touch:
#    - Docker volumes / database data
#    - docker-compose down / up
#    - The Flutter frontend
# =============================================================

set -euo pipefail

# ── Resolve paths regardless of where the script is called from ──
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKEND_DIR="$ROOT_DIR/marketplace-backend"
LOG_FILE="$BACKEND_DIR/backend_logs.txt"
PID_FILE="$ROOT_DIR/.backend.pid"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo ""
echo "========================================"
echo "   FixIt — Backend Startup"
echo "========================================"

# ── 1. Ensure DB container is running (data is never wiped) ──
echo ""
echo "[1/4] Checking PostgreSQL container..."
if [ "$(docker inspect -f '{{.State.Running}}' marketplace_db 2>/dev/null)" = "true" ]; then
    echo -e "      ${GREEN}marketplace_db is already running.${NC}"
else
    echo -e "      ${YELLOW}Container not running — starting it (data preserved)...${NC}"
    # 'docker start' resumes the existing container without touching the volume
    docker start marketplace_db
    echo "      Waiting for DB to become healthy..."
    RETRIES=20
    until docker exec marketplace_db pg_isready -U postgres -d marketplace_db -q 2>/dev/null; do
        RETRIES=$((RETRIES - 1))
        if [ "$RETRIES" -le 0 ]; then
            echo -e "      ${RED}ERROR: DB did not become ready in time. Check Docker.${NC}"
            exit 1
        fi
        sleep 2
    done
    echo -e "      ${GREEN}DB is ready.${NC}"
fi

# ── 2. Kill anything already on port 8080 ──
echo ""
echo "[2/4] Clearing port 8080..."
OLD_PID=$(lsof -ti tcp:8080 2>/dev/null || true)
if [ -n "$OLD_PID" ]; then
    kill -9 "$OLD_PID" 2>/dev/null && echo "      Killed stale process (PID $OLD_PID)." || true
else
    echo "      Port 8080 is free."
fi
rm -f "$PID_FILE"
sleep 1

# ── 3. Build the jar ──
echo ""
echo "[3/4] Building Spring Boot application (tests skipped)..."
cd "$BACKEND_DIR"
mvn clean package -DskipTests --no-transfer-progress -q
JAR=$(ls target/marketplace-backend-*.jar 2>/dev/null | head -n1)
if [ -z "$JAR" ]; then
    echo -e "${RED}ERROR: No jar found in target/. Build may have failed.${NC}"
    exit 1
fi

# ── 4. Start the backend ──
echo ""
echo "[4/4] Starting backend..."
echo "      Jar  : $JAR"
echo "      Logs : $LOG_FILE"
echo ""

nohup java -jar "$JAR" > "$LOG_FILE" 2>&1 &
BACKEND_PID=$!
echo "$BACKEND_PID" > "$PID_FILE"

echo -e "${GREEN}Backend started (PID $BACKEND_PID).${NC}"
echo ""
echo "  Tail logs : tail -f $LOG_FILE"
echo "  Stop      : kill \$(cat $PID_FILE)"
echo ""
echo "========================================"
echo -e "  ${GREEN}API running at http://localhost:8080${NC}"
echo "========================================"
echo ""
