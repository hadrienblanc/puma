#!/usr/bin/env bash
# End-to-end benchmark for responses with many headers.
#
# Usage:
#   benchmarks/local/str_headers_wrk.sh
#   PUMA_BENCH_HEADER_COUNT=50 benchmarks/local/str_headers_wrk.sh

set -euo pipefail

cd "$(dirname "$0")/../.."

HEADER_COUNT="${PUMA_BENCH_HEADER_COUNT:-20}"
PORT=19292
DURATION=10
CONNECTIONS=16
THREADS=4

cleanup() {
  if [[ -n "${PID:-}" ]]; then
    kill "$PID" 2>/dev/null || true
    wait "$PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

echo "Starting Puma with many_headers.ru (headers=$HEADER_COUNT)..."
PUMA_BENCH_HEADER_COUNT="$HEADER_COUNT" bundle exec bin/puma \
  -t 4 -b "tcp://127.0.0.1:$PORT" \
  test/rackup/many_headers.ru &
PID=$!
sleep 3

echo "Running wrk for ${DURATION}s (${THREADS} threads, ${CONNECTIONS} connections)..."
wrk -t"$THREADS" -c"$CONNECTIONS" -d"${DURATION}s" --latency "http://127.0.0.1:$PORT/"
