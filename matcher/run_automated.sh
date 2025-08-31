#!/bin/bash
echo "🚀 Starting Automated Matcher..."

export ORACLE_HOME=/usr/local/instantclient_21_11
export LD_LIBRARY_PATH=$ORACLE_HOME
export PATH=$ORACLE_HOME:$PATH

# Test Oracle connection
echo "🔗 Testing Oracle connection..."
if ! sqlplus -s APP/app_pwd@oracle-db:1521/XEPDB1 <<< "SELECT '✅ Connected' FROM dual; EXIT;" > /dev/null 2>&1; then
    echo "❌ Oracle connection failed! Retrying in 5 seconds..."
    sleep 5
    # Thử lại
    if ! sqlplus -s APP/app_pwd@oracle-db:1521/XEPDB1 <<< "SELECT '✅ Connected' FROM dual; EXIT;" > /dev/null 2>&1; then
        echo "❌ Oracle connection failed after retry!"
        exit 1
    fi
fi

echo "✅ Oracle connection successful!"
echo "🔄 Starting matcher in continuous mode..."

# Run matcher continuously
while true; do
    echo "$(date): 🔄 Running matcher..."
    if [ -f "/app/matcher" ]; then
        /app/matcher
    else
        echo "❌ Matcher binary not found! Building..."
        g++ -I$ORACLE_HOME/sdk/include -L$ORACLE_HOME -locci -lclntsh main.cpp -o matcher
        chmod +x /app/matcher
    fi
    sleep 5  # Wait 5 seconds before next run
done