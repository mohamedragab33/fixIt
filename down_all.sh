#!/bin/bash

# ==========================================
# FixIt - Services Marketplace
# Shutdown Script
# ==========================================

echo "🛑 Tearing down FixIt Application..."

echo "🧹 Stopping Backend (port 8080)..."
lsof -ti:8080 | xargs kill -9 2>/dev/null

echo "🧹 Stopping Frontend (port 8081)..."
lsof -ti:8081 | xargs kill -9 2>/dev/null
pkill -f "flutter run -d chrome" 2>/dev/null

# echo "🐘 Stopping Database container (marketplace_db)..."
# docker stop marketplace_db 2>/dev/null || echo "   (Database container not running or managed differently)"

echo "✅ All FixIt services have been shut down."
