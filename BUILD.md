# BUILD — logsum (Shell)

Date: 2026-12-06. Status: built and tested locally, staged, NOT published.

## What it does

Log file summarizer. Reports total line count, counts by level keyword
(first whole-word case-insensitive token wins; FATAL/ERROR/WARN/INFO/
DEBUG/TRACE, WARNING folded into WARN, no level = NONE), first and
last timestamps (ISO 8601 and syslog formats recognized at line start),
and the top repeated messages with timestamps stripped. Reads files or
stdin. Deterministic: LC_ALL=C sorting, count-descending then
message-ascending for the top list.

Fleet shape: one bash script, CLI + MCP stdio server over the same
logic (tool: log_summary, taking text or path). CLI mode needs only
bash, awk, sort; MCP mode additionally needs jq (declared dependency).
No network access.

## Test output

```
$ bash -n logsum        (syntax clean; shellcheck not installed here)
$ bash test/run_tests.sh
PASS app.log summary
PASS stdin matches file
PASS syslog contains: lines: 3
PASS syslog contains:   ERROR: 1
PASS syslog contains:   INFO: 1
PASS syslog contains:   NONE: 1
PASS syslog contains: first_timestamp: Jan  5 09:00:01
PASS syslog contains: last_timestamp: Jan  5 09:02:01
PASS --top 2
PASS empty input
PASS mcp initialize
PASS mcp tools/list
PASS mcp tools/call summary
ALL TESTS PASSED
```

13 checks, all passing, including an exact-match expected report for
the 10-line ISO fixture and a full MCP round-trip over stdio.

One bug found and fixed during the build: a RETURN trap referencing
function-local temp paths fired on later function returns under
`set -u`; temp files are now removed explicitly at the end of the
summarize function.

## Files

- logsum — the tool (single bash script, executable)
- test/run_tests.sh — test harness
- test/fixtures/app.log — ISO 8601 fixture (10 lines)
- test/fixtures/syslog.log — syslog fixture (3 lines)
- test/expected-app.txt — exact expected report for app.log
- README.md, LICENSE (MIT), server.json (io.github.CloudCorpRecords/logsum)
- BUILD.md — this record
