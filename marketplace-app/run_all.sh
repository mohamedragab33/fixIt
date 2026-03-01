#!/bin/bash

# ==========================================
# FixIt - Services Marketplace (MVP)
# All-in-One Startup Script
# ==========================================

echo "🚀 Starting Local Environment setup..."

# 1. Start Database (Assuming Docker is being used based on your setup)
echo "🐘 Checking PostgreSQL (PostGIS) container..."
if docker ps | grep -q 'marketplace_db'; then
    echo "✅ Database is already running."
else
    echo "⚠️ Database container 'marketplace_db' is not running! Starting it now..."
    docker start marketplace_db || echo "If you don't have a container named marketplace_db, please start your PostgreSQL database manually."
fi

sleep 2

# 2. Free up backend port if it's currently occupied
echo "🧹 Cleaning up old backend processes on port 8080..."
lsof -ti:8080 | xargs kill -9 2>/dev/null

# 3. Build and Start Backend
echo "☕ Starting Spring Boot Backend ( marketplace-backend )..."
cd marketplace-backend || exit
# Run the backend in the background so the script can continue
mvn spring-boot:run > backend_logs.txt 2>&1 &
BACKEND_PID=$!

echo "⏳ Waiting for the backend to initialize (15 seconds)..."
echo "   (You can view the backend logs at IdeaProjects/marketplace-backend/backend_logs.txt)"
sleep 15

# 4. Start Frontend targeting macOS
echo "📱 Starting Flutter Frontend ( marketplace-app ) on macOS natively..."
cd ../marketplace-app || exit

# Trap EXIT signal (like pressing Ctrl+C) to automatically kill the background Spring Boot process
trap "echo '🛑 Stopping Backend...'; kill -9 $BACKEND_PID 2>/dev/null; exit" EXIT INT TERM

# Run Flutter interactively on the local browser
echo "🎉 Everything is running! Press 'q' inside Flutter to quit, which will also stop the backend."
/opt/homebrew/bin/flutter run -d chrome

# The script stops here while Flutter is running.
# When the user quits Flutter, the trap will execute and kill the Spring Boot backend.
