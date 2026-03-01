#!/bin/bash
echo "🔄 Restarting FixIt Frontend..."
lsof -ti:8081 | xargs kill -9 2>/dev/null
cd marketplace-app
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8081 > frontend_logs.txt 2>&1 &
echo "✅ Frontend started on http://127.0.0.1:8081 ! Tail frontend_logs.txt to view output."
