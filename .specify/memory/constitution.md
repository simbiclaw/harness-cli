<!--
Sync Impact Report
==================
Version change: (unmodified template scaffold) → 1.0.0
Modified principles: none — initial ratification; all eight principles are new
Added sections:
  - Core Principles (I–VIII)
  - Additional Constraints
  - Development Workflow & Quality Gates
  - Governance
Removed sections: none
Placeholders resolved: PROJECT_NAME, PRINCIPLE_1..8_{NAME,DESCRIPTION},
  SECTION_2/3_{NAME,CONTENT}, GOVERNANCE_RULES, CONSTITUTION_VERSION,
  RATIFICATION_DATE, LAST_AMENDED_DATE — none intentionally deferred
Deferred TODOs: none
Source material (per user input "docs/conventions/, docs/adr/"):
  docs/conventions/ (8 convention docs) + docs/adr/ (ADR-0001..0004);
  repo context (CLAUDE.md) used only for cross-references.
Scratch notice: this report is temporary material for human review of the
ratification — remove it before the file is committed.
-->

# harness-cli Constitution

The system of record is `docs/`. Three products (`Argus`, `Metis`, `Hermes`)
are built end-to-end by agents; humans steer. This constitution is the supreme
governance document for how that work is executed and verified. Detailed
runtime guidance lives in `docs/conventions/` and `docs/PLANS.md`; standing
architecture decisions live in `docs/adr/`. Where practice and this document
conflict, this document wins, and the conflict is resolved through the
Governance procedure — not by quietly ignoring one side.

## Core Principles

### I. PEV Loop Is the Atomic Unit of Work

Every milestone in every ExecPlan traverses Plan → Execute → Verify. The loop
is the primitive that gates all state transitions — not a suggestion or a
pattern.

- **Plan is contract formation.** A failing Acceptance Test — plus a failing
  structural test whenever the milestone touches a harness rule — MUST exist
  before the first line of implementation code. A milestone that cannot carry
  a behavioral test MUST say so explicitly (`Behavioral Test: none —` followed
  by a justification); absence without justification is a Plan-phase defect.
- **Execute is sandboxed implementation against the contract**, performed by a
  dispatched subagent — never inline in the orchestrating session. Linters,
  formatters, and structural tests MUST pass before handoff to verification.
- **Verify is deterministic sensors plus adversarial falsification.** A
  Progress checkbox flips `[ ]` → `[x]` only on a CONFIRMED verdict from the
  independent verifier. Unverified claims do not flip checkboxes, ever.
- **State transitions are permissioned.** Checkbox flips, milestone advances,
  and escalations are each gated by a verification outcome or a human ruling.
  There are no silent state transitions; every iteration leaves a commit trail
  with `Plan:` and `Decision:` trailers.
- **The Arbiter is the sole committer.** Planner, Executor, and Verifier write
  working-tree artifacts and never commit. Each milestone yields two commits:
  the RED commit (failing test alone) precedes the GREEN commit
  (implementation + verdict + flip), preserving the red→green boundary in
  history.
- Persistent P/E/V agent roles carry the feedback arc across milestones; each
  Verifier dispatch is context-stripped (commit SHA, test name, milestone
  spec) to prevent confirmation bias from accumulating across confirmations.

Rationale: derived from the "Code as Agent Harness" survey (arXiv 2605.18747
§3.4) and extended with an adversarial verifier beyond deterministic sensors.
Full mechanics: `docs/conventions/pev-loop.md`.

### II. Verification Floor (NON-NEGOTIABLE)

No milestone is done until proof of behavior exists.

- Every milestone carries an `Acceptance Test:` line naming one runnable test
  that exercises an **externally observable property**: exit code, bytes on
  stdout/stderr, files written, or side effects on managed resources. Internal
  return values, mock-call assertions, and "no exception was raised" are not
  sufficient as the sole acceptance criterion.
- The test is written first (the RED commit) or in the same commit as the
  implementation — never after.
- After all milestones complete, an end-to-end integration test MUST run
  against real data (no mocks, no stubs) as the final gate before the plan
  archives. For Argus this means real INTENTS tree data and real call
  transcripts.
- External HTTP integrations are tested against recorded transcripts
  (`tests/cassettes/`); live-network tests do not count toward the floor.
- A flaky test is a bug. Re-running CI does not flip a checkbox; the test is
  fixed.
- Flipping a checkbox invokes the Verifier: the named Acceptance Test re-runs
  in a clean checkout. Pass writes "verified at SHA"; fail reverts the flip
  and records a Surprises entry.

Details and the per-layer test floor: `docs/conventions/verification-floor.md`.

### III. Adversarial Verification (NON-NEGOTIABLE)

Verification is adversarial, not confirmatory.

- The implementer (A) and the verifier (B) are different agents. B receives
  the spec and acceptance criteria — never A's implementation reasoning,
  commit messages, or notes. B's prompt is "prove this doesn't work."
- B MUST design and run at least one edge case the Acceptance Test does not
  cover, in addition to re-running the named tests.
- A and B never communicate directly. The human or orchestrating agent reads
  B's verdict and decides.
- A fix by A triggers a fresh B verification. There is no incremental
  approval.
- REJECTED verdicts produce typed implementation-notes entries matched to the
  failure class (see Additional Constraints), and the loop returns to Plan
  with B's findings as input.

Details: `docs/conventions/verification-floor.md` (adversarial rules 1–6).

### IV. Ask Before Assuming

Three tiers govern escalation. When unsure of the tier, default to the most
cautious: pausing costs minutes; an unflagged Tier C decision shipped to users
costs hours to days.

- **Tier A — proceed silently:** reversible, internal, stylistic calls. Log a
  Decision Log entry only if the choice shaped the implementation in a
  non-obvious way.
- **Tier B — proceed and flag:** new module, peer of a vetted dependency
  (dep-vetter still runs first), bounded refactor. Decision Log entry with
  rationale; flag in the next milestone commit body.
- **Tier C — stop and ask:** new top-level dependency, on-disk format changes,
  CLI surface changes, config/env schema changes, stdout format changes,
  deletions over 100 lines, `pyproject.toml` changes outside dev groups,
  framework and external-service choices, and every path in
  `.claude/sensitive-paths.txt`. Park the question in the active ExecPlan's
  **Awaiting Steering** section with the options and a default-if-not-decided
  deadline. Do not proceed on related milestones until the human resolves it.
- An unresolved Tier C question blocks autonomous work (PEV Block state).

Details: `docs/conventions/ask-threshold.md`.

### V. Evidence, Not Confidence

Decisions under uncertainty cite evidence or flag the uncertainty explicitly.
Generic confidence is a defect.

- Every Decision Log entry's rationale has exactly one of three shapes:
  **Cited** (primary source: project docs, source code, RFCs, PEPs,
  language standards), **Empirical** (an in-repo experiment under
  `docs/experiments/<NNNN>-<name>/` with a runnable script and captured
  output), or **Marked-as-guess** (`Confidence: low.` plus a `Revisit:`
  deadline mirrored in Surprises & Discoveries).
- Confidence phrases — "standard approach", "best practice", "industry
  standard", "canonical", and kin — are forbidden in Decision Log entries and
  enforced by structural test. The urge to write one means you are guessing:
  use the Marked-as-guess shape, or better, spend the 15 minutes writing the
  experiment.
- Aggregator articles, ranking lists, tutorial sites, and Wikipedia survey
  articles are not evidence for an engineering decision.
- Ambiguity in a verdict becomes `requires-review` — never pass/fail by guess
  (ADR-0001 evidence-citation rule).

Details: `docs/conventions/i-dont-know-protocol.md`.

### VI. Quarantined Nondeterminism (NON-NEGOTIABLE)

Model nondeterminism exists only in the proposer, which lives in `io/`.

- `core/` never imports an LLM client. The grounding gate never imports the
  proposer. Corroboration aggregation is pure — no model, no clock, no RNG.
- The evaluation contract is two-stage and pure:
  `raw = score(facts, rubric)` then `adjusted = adjust(raw, history)`.
  `score` never receives history; a precedent never enters the raw lane.
- A model-proposed score is quarantine material only: it enters neither stage
  and is never the shipped number. Proposed-vs-derived divergence is logged
  as a drift probe, never as a result.
- Every verdict cites the specific evidence supporting it — transcript span,
  tree node, or rubric entry. The verdict type has no "no-citation" variant.
  Grounding attaches to spans and nodes, never to bare numbers.
- Same grounded inputs + same rubric version + same anchored precedents MUST
  re-derive identical raw and adjusted verdicts (replayability).

Contract source: ADR-0001. Operating invariants and layer fences: the
pipeline spec (`docs/PRD/process-derivation-pipeline-spec-v5.html`), which
governs when in doubt.

### VII. The INTENTS Tree Is the Single Source of Behavioural Truth

- The INTENTS tree is a git-versioned, path-as-ontology data artefact. The
  filesystem path encodes the ontology (`<type>.<slug>.<ext>`); slugs are
  permanent and renaming is a breaking change.
- Consumers read at a pinned git-SHA epoch declared in config. Running
  against a floating (unpinned) tree is forbidden. Rollback is
  `git checkout <sha>` — a filesystem operation, not a migration.
- Bottom-up authority: when the tree and a derived compute graph disagree,
  the tree wins. Calibration is a write-time property enforced by file
  ownership (`_meta/ownership.yaml` — exactly one producer per file, zero
  orphans); there is no runtime calibration domain.
- Consumers are read-only. No code path opens an INTENTS file for writing;
  corrections re-enter through the transformation layer's build pipeline with
  human approval gates.
- Nine reader interfaces collapse to one Provider with three epistemic-class
  reads — rubric, facts, history (ADR-0001) — because that is what the two
  evaluation stages actually consume.
- Walking the tree is the query: filesystem over RAG at read time. Embeddings
  are build-time artefacts, not read-time services.
- Introducing a second independent knowledge source read at runtime re-opens
  the calibration decision (ADR-0003's named gate): revisit the ADR first.

Sources: ADR-0002, ADR-0003, ADR-0004.

### VIII. Layered Architecture

`src/argus/` is partitioned `types → config → io → core → cli`. A module in
layer N imports only from layers ≤ N.

- Enforcement is redundant on purpose: `import-linter` in CI plus the
  AST-based structural test. Both MUST pass; the redundancy is a backstop,
  not an option.
- The fences are load-bearing: quarantining the model client (Principle VI)
  and keeping the pure stages pure are instances of this discipline and take
  precedence over convenience.
- When a downward import seems necessary, restructure: pass the value in as a
  parameter, move glue up a layer, or reorder I/O before core runs. If the
  layering itself is wrong for the codebase, open an ExecPlan to revise the
  rule — never silently bypass it.

Details: `docs/conventions/layering.md`.

## Additional Constraints

### Dependencies and secrets

- Every direct dependency — including dev dependencies — passes the
  dep-vetter's four checks before adoption: package age over 30 days on PyPI,
  over 1000 weekly downloads, a source commit within the last 90 days, and a
  compatible license (MIT, Apache-2.0, BSD-2-Clause, BSD-3-Clause, ISC,
  MPL-2.0, PSF-2.0 by default). Any failure rejects; a human override is
  explicit, token-marked, and audited.
- Every direct dependency in `pyproject.toml` carries a Decision Log entry
  naming the package and its rationale; a structural test walks the manifest
  and fails CI otherwise.
- Pinning: lower bounds only (`>=`, `~=`); never `latest`, `*`, or unbounded
  ranges; `uv.lock` holds exact versions and is committed; lockfile changes
  carry a Decision Log entry naming the prompt.
- The repo holds no live secrets, ever. `.env` is gitignored; `.env.example`
  carries stubs only; runtime secrets come from env vars or user config.
  gitleaks runs pre-commit on staged changes and in CI over full history.
  A detected secret means rotation first, then history rewrite, under a new
  ExecPlan. Errors and logs MUST redact secret values.

Details: `docs/conventions/deps-and-secrets.md`.

### Commit hygiene

- Format: `<type>(<scope>): <subject>` with `Plan:` (ExecPlan path plus
  `#milestone-N`) and `Decision:` (one-line rationale, or "implementation
  only") trailers. The subject is imperative mood, 12–72 chars, verb + noun;
  vague subjects are rejected.
- Every checkbox flip is its own commit and claims completion; structural
  tests pass before any flip. A flip that breaks a structural test is
  reverted and the failure fixed before re-flipping.
- Pushed commits are never amended. Force-push is blocked unless the human
  explicitly sets the unlock variable for one push, with a Decision Log entry
  recording why.

Details: `docs/conventions/commit-hygiene.md`.

### Implementation notes

- One notes file per milestone, beside the plan
  (`docs/exec-plans/active/NNNN-notes/M<N>.md`); the directory moves with the
  plan to `completed/` or `archived/`.
- Entries are typed: `[plan-confirmed]`, `[discovery]`, `[deviation]` (with
  all four devgrid fields — what the plan said / what the code revealed /
  conservative choice / revisit), `[human-todo]`.
- The verifier's verdict IS a notes entry; the arbiter routes on entry type.
  This feedback gate is enforced by structural test.
- Deviations and human-todos fold into the plan's Outcomes & Retrospective at
  completion, so the next attempt does not rediscover today's surprises.

Details: `docs/conventions/implementation-notes.md`.

## Development Workflow & Quality Gates

1. **Session start:** read the newest file in `docs/exec-plans/active/`
   end-to-end, Surprises & Discoveries first. Do not start work inside a plan
   you have not read.
2. **ExecPlans** follow the rubric in `docs/PLANS.md`: purpose, big picture,
   file scope, milestones with named Acceptance Tests, a Decision Log with
   evidence-shaped rationales, an Awaiting Steering section for open Tier C
   questions, and Outcomes & Retrospective.
3. **Before executing** a drafted plan, scan every consequential decision
   against the Tier C checklist; Tier C items go to Awaiting Steering with
   options and a default deadline. Tier C questions are never decided
   unilaterally by the agent.
4. **Every milestone** traverses the PEV loop (Principle I); its boundary
   rules (start / end / restart / block) are normative.
5. **Gates are mechanical.** Structural tests (`.claude/tests/`), hooks
   (sensitive paths, dep-vet records, force-push unlock, commit trailers),
   and `import-linter` enforce this constitution's rules. A hook block names
   its remediation — follow it. A structural-test failure names the file,
   line, and required fix.
6. **Custodians run on a schedule:** the doc-gardener surfaces stale docs,
   broken cross-references, and expired `Revisit:` deadlines; the
   garbage-collector opens cleanup ExecPlans rather than deleting
   autonomously.

## Governance

- **Supremacy.** This constitution supersedes ad-hoc practice and per-session
  judgment. Convention docs and ADRs elaborate it; where they conflict with
  it, this document wins and the conflict is resolved through amendment —
  not by quietly ignoring one side.
- **The spec is the contract.** For the Argus eval pipeline, the process
  derivation spec (`docs/PRD/process-derivation-pipeline-spec-v5.html`) and
  ADR-0001..0004 govern the invariants this constitution summarizes; when in
  doubt, the spec governs.
- **Amendment procedure.** An amendment is a documentation change that:
  records what changed and why with evidence in the "I don't know" shapes,
  bumps the version per the policy below, carries a Sync Impact Report for
  human review (removed before commit), and — for architecture-level
  changes — lands an ADR first. Tier C questions embedded in an amendment go
  through Awaiting Steering.
- **Versioning.** MAJOR: principle removal or incompatible redefinition.
  MINOR: new principle/section or materially expanded guidance. PATCH:
  clarifications and wording. Initial ratification is 1.0.0.
- **Compliance review.** Compliance is verified mechanically first —
  structural tests, hooks, and lint at every commit and in CI; humans review
  verdicts and Tier C resolutions. The doc-gardener audits documentation
  drift against this document.
- **Promotion rule.** When the same rule is violated twice by the agent
  across different ExecPlans, the documentation has failed: promote it one
  step left — documentation → structural test → hook → CI gate →
  architecture. Do not try harder to remember; move the rule into code.
- **Runtime guidance.** `docs/conventions/*.md`, `docs/PLANS.md`, and
  `docs/adr/*.md` are the operative detail behind every principle here. Read
  the relevant file before non-trivial work.

**Version**: 1.0.0 | **Ratified**: 2026-10-20 | **Last Amended**: 2026-10-20
