#!/bin/bash

# ==========================================
# FixIt - Services Marketplace
# Restart Script
# ==========================================

echo "🔄 Restarting FixIt Application..."

# Ensure we're in the correct directory
cd "$(dirname "$0")" || exit

# 1. Stop all services
./down_all.sh

echo "⏳ Waiting a moment for ports to clear..."
sleep 2

# 2. Start all services back up
./run_all.sh
