#!/usr/bin/env bash
# Runs a CloudWatch Logs Insights query and prints its rows, tab-separated.
set -euo pipefail

if [ $# -ne 4 ]; then
  echo "usage: query.sh LOG_GROUP START END QUERY  (START and END in UTC, e.g. 2026-11-19T13:40:00Z)" >&2
  exit 2
fi
group=$1
query=$4

epoch() {
  date -u -d "$1" +%s 2>/dev/null || { echo "query.sh: not a time: $1" >&2; exit 2; }
}
start=$(epoch "$2")
end=$(epoch "$3")
if [ "$end" -le "$start" ]; then
  echo "query.sh: END is not after START" >&2
  exit 2
fi

id=$(aws logs start-query --log-group-name "$group" --start-time "$start" --end-time "$end" \
  --query-string "$query" --output text --query queryId)

# Stop the query if anything below fails, so it does not run on.
trap 'aws logs stop-query --query-id "$id" >/dev/null 2>&1 || true' ERR INT TERM

for _ in $(seq 1 60); do
  status=$(aws logs get-query-results --query-id "$id" --output text --query status)
  case $status in
    Complete) break ;;
    Failed | Cancelled | Timeout | Unknown)
      echo "query.sh: the query ended $status" >&2
      exit 1
      ;;
  esac
  sleep 1
done
if [ "$status" != Complete ]; then
  aws logs stop-query --query-id "$id" >/dev/null 2>&1 || true
  trap - ERR
  echo "query.sh: the query took over 60 seconds; narrow the window or the log group" >&2
  exit 1
fi

aws logs get-query-results --query-id "$id" --output json | python3 -c '
import json, sys
r = json.load(sys.stdin)
def clean(v):
    return " ".join(str(v).split())
rows = [[f for f in row if f["field"] != "@ptr"] for row in r.get("results", [])]
if rows:
    print("\t".join(f["field"] for f in rows[0]))
for row in rows:
    print("\t".join(clean(f.get("value", "")) for f in row))
rows = len(rows)
scanned = int(r.get("statistics", {}).get("recordsScanned", 0))
print(f"({rows} rows, {scanned} records scanned)", file=sys.stderr)
'
