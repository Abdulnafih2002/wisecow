
#!/bin/bash

# Application Health Checker

set -u

# Change this URL to your application's health endpoint
APP_URL="${1:-http://localhost:3000/health}"

TIMEOUT=5

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/logs/app_health.log"

mkdir -p "$(dirname "$LOG_FILE")"

TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# Get HTTP status code and response time
RESULT=$(curl -sS -o /dev/null \
    -w "%{http_code} %{time_total}" \
    --connect-timeout "$TIMEOUT" \
    --max-time "$TIMEOUT" \
    "$APP_URL" 2>/dev/null)

if [[ $? -ne 0 || -z "$RESULT" ]]; then
    STATUS_CODE="000"
    RESPONSE_TIME="N/A"
    APP_STATUS="DOWN"
else
    read -r STATUS_CODE RESPONSE_TIME <<< "$RESULT"

    if [[ "$STATUS_CODE" =~ ^2[0-9][0-9]$ ]]; then
        APP_STATUS="UP"
    else
        APP_STATUS="DOWN"
    fi
fi

if [[ "$APP_STATUS" == "UP" ]]; then
    MESSAGE="[$TIMESTAMP] UP - $APP_URL | HTTP $STATUS_CODE | Response time: ${RESPONSE_TIME}s"
    echo "$MESSAGE" | tee -a "$LOG_FILE"
else
    MESSAGE="[$TIMESTAMP] DOWN - $APP_URL | HTTP $STATUS_CODE | Application unavailable or unhealthy"
    echo "$MESSAGE" | tee -a "$LOG_FILE"
fi
