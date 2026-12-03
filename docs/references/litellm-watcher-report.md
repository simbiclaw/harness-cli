# Doc2Graph → 192.168.3.231:4000 — 12h request mining report

**For litellm-watcher** (model service performance optimization). Compiled 2026-08-28 from workflow task outputs (w8ar0a5v6 pre-fix; wrvmgtqx8/wf_7bfe37c8-7cf/journal + /tmp/doc2graph-runs survivors post-fix).

## Verified before/after delta (directional — logs truncated, sources heterogeneous)

| Metric | Before | After | Verdict |
|---|---|---|---|
| Retries | 4 | 137 visible (dominated by one server 500-storm window: 117 lines) | Worse but not comparable |
| Timeouts | 0 | 5 (incl. 1 budget exhaustion @1830s) | New failure mode |
| Fallbacks | 26b→26b (self) | genuine 26b→12b, but SILENT | Better in kind, worse in observability |
| JSON-repairs | 11 | 21 | Unchanged in character — deterministic no-op at temp 0.0 |
| Errors | 18 | ~20 LAN-attributable (7 were Claude orchestrator ConnectionRefused, not the LAN) | Composition shifted → server-5xx + timeout |
| Throughput | median 17s / mean 21.9s / max 230s | median 17s / mean 36.5s / max 231s; ~2/3 of stage-3 from _flesh.json cache (141/185 slots) | Heavy tail persisted; cold-load under-measured |

## Ranked findings

1. **Deterministic JSON-repair no-op at temp 0.0** — identical parse error at the same char offset across all 3 attempts, on both models. New 30/60/120s backoff makes it strictly worse (6 requests + ~210s sleep for zero gain). Fix: server `response_format: json_schema` / constrained decoding, or temp>0 on repair; client: short-circuit repeated error signatures. → **Server: json_schema = highest-impact single change.**
2. **Server cold-start 500 storm** — 114/117 retry lines were HTTP 500 in first batches after two leaves launched simultaneously (13:39:54); 19/86 images (22%) lost tags; client amplified 6× with no circuit breaker. Fix: warmup/health gate, prefer 503+Retry-After, client 5xx budget + stagger cold-start.
3. **Fallback observability** — silent (`falling back` has 0 hits in logs). Add a debug line.
4. **Latency tail is step-count-driven** (~8.7s/step): 5–6-step routines 123–231s; 20-routine leaf ≈10 min. Fix: server max_num_seqs headroom / streaming; client parallelize within cap.
5. **Stage-3 budget exhaustion** — 公司设立 burned 1830s → 0/1 routines rc=2. Fix: idle-timeout < share of budget; chunk long gens.
6. **Error fidelity** — client TypeError `'NoneType' object does not support item assignment` / `meta.get("ocr_text","")` on null masks real HTTP-500. Fix: unvalidated parse/None returns across stage-2 + vision.
7. **Output-quality floor** — 18/49 vision tags literally "unknown"; 22% images silently untagged.

## What is NOT confirmed (no log evidence)
- Streaming/backoff/in-flight-cap behavior is not_visible anywhere — logs never instrumented (`stream`/`sleep`/`semaphore` = 0 hits). Old 5s fixed sleep equally unmeasurable.
- No broadcast_shapes / 500-after-fix / server-503 evidence in this set.

## Lowest-effort server-side wins (for litellm-watcher)
A) json_schema constrained decoding → #1  ·  B) health/warmup gate + 503 Retry-After → #2  ·  C) fallback log line → #3  ·  D) max_num_seqs headroom / streaming long gens → #4/#5