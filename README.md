# logsum

A log file summarizer: line count, counts by level keyword, first and
last timestamps, and the top repeated messages. One bash script, no
build step. Reads files or stdin, fully local, deterministic output
(LC_ALL=C ordering).

Part of the CloudCorpRecords fleet: the same script works as a CLI and
as an MCP server.

## CLI

```
$ logsum app.log
lines: 10
levels:
  ERROR: 3
  WARN: 1
  INFO: 4
  DEBUG: 1
  NONE: 1
first_timestamp: 2026-01-05T10:00:01Z
last_timestamp: 2026-01-05T10:05:44Z
top_messages:
  3 x ERROR failed to connect to database
  3 x INFO service started
  ...
```

Level detection: the first whole-word, case-insensitive level token in
a line wins (FATAL, ERROR, WARN/WARNING, INFO, DEBUG, TRACE; WARNING
folds into WARN); lines with no level count as NONE. Timestamps are
recognized in ISO 8601 and syslog formats at the start of a line, and
are stripped before messages are grouped. `--top N` sets how many top
messages print (default 5).

## MCP

`logsum mcp` serves one tool over stdio: `log_summary`, taking `text`
(log content) or `path` (a log file), plus an optional `top`. MCP mode
requires jq; CLI mode needs only bash, awk, and sort.

## Tests

```
bash test/run_tests.sh
```

Fixture-driven: an ISO-timestamp app log with an exact expected
report, a syslog fixture, --top, empty input, and a full MCP
round-trip (initialize, tools/list, tools/call).

## License

MIT
