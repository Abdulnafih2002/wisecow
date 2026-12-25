
#!/bin/bash

# System Health Monitoring Script

set -u

CPU_THRESHOLD=80
MEMORY_THRESHOLD=80
DISK_THRESHOLD=80
PROCESS_THRESHOLD=200

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/logs/system_health.log"

mkdir -p "$(dirname "$LOG_FILE")"

# Record monitoring output
log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Compare CPU statistics over one second
read_cpu_stats() {
    awk '/^cpu / {
        total=0
        for (i=2; i<=NF; i++) total += $i
        idle=$5
        print total, idle
    }' /proc/stat
}

read -r TOTAL1 IDLE1 < <(read_cpu_stats)
sleep 1
read -r TOTAL2 IDLE2 < <(read_cpu_stats)

TOTAL_DIFF=$((TOTAL2 - TOTAL1))
IDLE_DIFF=$((IDLE2 - IDLE1))

if (( TOTAL_DIFF > 0 )); then
    CPU_USAGE=$(awk -v t="$TOTAL_DIFF" -v i="$IDLE_DIFF" \
        'BEGIN { printf "%.2f", ((t-i)/t)*100 }')
else
    CPU_USAGE=0
fi

# Calculate memory usage percentage
MEMORY_USAGE=$(free | awk '/Mem:/ {
    if ($2 > 0) printf "%.2f", (($2-$7)/$2)*100
    else print "0.00"
}')

# Calculate root filesystem disk usage
DISK_USAGE=$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')

# Count running processes
PROCESS_COUNT=$(ps -e --no-headers | wc -l)

log_message "========== SYSTEM HEALTH REPORT =========="
log_message "Hostname: $(hostname)"
log_message "CPU Usage: ${CPU_USAGE}%"
log_message "Memory Usage: ${MEMORY_USAGE}%"
log_message "Disk Usage: ${DISK_USAGE}%"
log_message "Running Processes: ${PROCESS_COUNT}"

ALERT_COUNT=0

check_threshold() {
    local metric="$1"
    local value="$2"
    local threshold="$3"

    if awk -v v="$value" -v t="$threshold" 'BEGIN {exit !(v > t)}'; then
        log_message "WARNING: $metric exceeded threshold ($value > $threshold)"
        ALERT_COUNT=$((ALERT_COUNT + 1))
    else
        log_message "OK: $metric is within threshold"
    fi
}

check_threshold "CPU" "$CPU_USAGE" "$CPU_THRESHOLD"
check_threshold "Memory" "$MEMORY_USAGE" "$MEMORY_THRESHOLD"
check_threshold "Disk" "$DISK_USAGE" "$DISK_THRESHOLD"
check_threshold "Process count" "$PROCESS_COUNT" "$PROCESS_THRESHOLD"

if (( ALERT_COUNT > 0 )); then
    log_message "FINAL STATUS: WARNING - $ALERT_COUNT alert(s) detected."
else
    log_message "FINAL STATUS: HEALTHY - All metrics are within thresholds."
fi

log_message "=========================================="
