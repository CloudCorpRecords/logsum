#!/usr/bin/env bash
# logsum test harness: fixture-driven, asserted output.
set -u
export LC_ALL=C
cd "$(dirname "$0")/.."
LOGSUM=./logsum
fail=0

check() {
  # $1 name, $2 expected file, $3... command
  local name=$1 expected=$2; shift 2
  local got
  got=$("$@" 2>&1)
  if [ "$got" = "$(cat "$expected")" ]; then
    echo "PASS $name"
  else
    echo "FAIL $name"
    diff <(cat "$expected") <(printf '%s\n' "$got") | head -20
    fail=1
  fi
}

check "app.log summary" test/expected-app.txt "$LOGSUM" test/fixtures/app.log

# stdin path must match file path
got_stdin=$("$LOGSUM" < test/fixtures/app.log)
if [ "$got_stdin" = "$(cat test/expected-app.txt)" ]; then
  echo "PASS stdin matches file"
else
  echo "FAIL stdin matches file"
  fail=1
fi

# syslog fixture: 3 lines, 1 ERROR, 1 INFO, 1 NONE, syslog timestamps
got=$("$LOGSUM" test/fixtures/syslog.log)
for want in "lines: 3" "  ERROR: 1" "  INFO: 1" "  NONE: 1" \
            "first_timestamp: Jan  5 09:00:01" "last_timestamp: Jan  5 09:02:01"; do
  if printf '%s\n' "$got" | grep -qF "$want"; then
    echo "PASS syslog contains: $want"
  else
    echo "FAIL syslog missing: $want"
    fail=1
  fi
done

# --top limits the message list
count=$("$LOGSUM" --top 2 test/fixtures/app.log | awk '/^top_messages:/{f=1;next} f' | grep -c ' x ')
if [ "$count" = "2" ]; then
  echo "PASS --top 2"
else
  echo "FAIL --top 2 (got $count rows)"
  fail=1
fi

# empty input
got=$("$LOGSUM" < /dev/null)
if printf '%s\n' "$got" | grep -q "^lines: 0$"; then
  echo "PASS empty input"
else
  echo "FAIL empty input"
  fail=1
fi

# MCP round-trip: initialize, tools/list, tools/call with inline text
mcp_out=$(printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}' \
  '{"jsonrpc":"2.0","method":"notifications/initialized"}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"log_summary","arguments":{"text":"2026-01-05T10:00:01Z INFO hello\n2026-01-05T10:00:02Z ERROR boom\n"}}}' \
  | "$LOGSUM" mcp)
if printf '%s' "$mcp_out" | grep -q '"name":"logsum"'; then
  echo "PASS mcp initialize"
else
  echo "FAIL mcp initialize"; fail=1
fi
if printf '%s' "$mcp_out" | grep -q '"name":"log_summary"'; then
  echo "PASS mcp tools/list"
else
  echo "FAIL mcp tools/list"; fail=1
fi
if printf '%s' "$mcp_out" | grep -q 'lines: 2'; then
  echo "PASS mcp tools/call summary"
else
  echo "FAIL mcp tools/call summary"; fail=1
fi

if [ "$fail" = "0" ]; then
  echo "ALL TESTS PASSED"
else
  echo "SOME TESTS FAILED"
fi
exit "$fail"
