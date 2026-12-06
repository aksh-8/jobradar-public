#!/usr/bin/env bash
# Linux counterpart of scripts/run_discovery.ps1, for cron or a systemd timer on Linux/macOS.
#
# It writes the same three files as the Windows runner because the dashboard header reads
# logs/last_run_status.txt (backend/main.py _discovery_health) and expects exactly
# "[<timestamp>] Exit code: <n>" or "[<timestamp>] Runner failure: ...".
#
# No lock is needed: systemd never starts a oneshot unit again while the previous run is still active,
# which is what the Windows runner's mutex was for.
set -uo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs
log="logs/jobradar-$(date +%F).log"
status="logs/last_run_status.txt"
errors="logs/errors_in_last_run.txt"

for required in .venv/bin/python .env config/resume_profile.json; do
    if [ ! -e "$required" ]; then
        failure="[$(date -Iseconds)] Runner failure: missing $required"
        echo "$failure" | tee -a "$log" > "$status"
        echo "$failure" > "$errors"
        exit 1
    fi
done

echo "[$(date -Iseconds)] Starting JobRadar discovery." | tee -a "$log"
.venv/bin/python -m agent.discovery "$@" 2>&1 | tee -a "$log"
code=${PIPESTATUS[0]}

line="[$(date -Iseconds)] Exit code: $code"
echo "$line" > "$status"
echo "$line" | tee -a "$log"
if [ "$code" -ne 0 ]; then
    echo "$line" > "$errors"
else
    echo "No errors in the last run." > "$errors"
fi
exit "$code"
