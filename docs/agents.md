# Worker sessions

Every pi worker runs with `--session-id <agent-name>`. Sessions are kept in
`~/.pi/agent/sessions/--home-ageralis-Projects-kit-nimony--/<timestamp>_<session-id>.jsonl`;
token and cost totals can be summed from the assistant lines' `message.usage`
and grouped by the role and wave below. Costs there are pi's estimates
(`cost.totalFromProvider` is `false` for deepseek-flash), not DeepSeek's bill.

| Session id | Role | Wave | Task card summary | Start date |
|---|---|---|---|---|
| `w0-spike` | platform FFI spike | 0 | `ffi/sdl_core.nim` + `ffi/vendor.nim`: window, events, time, filesystem, main callbacks, clean shutdown | 2026-12-14 |
