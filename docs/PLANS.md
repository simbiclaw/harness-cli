# PLANS.md — the ExecPlan rubric

This file defines the shape every ExecPlan in this repository takes. Read it once when you are creating or substantially editing a plan; it does not need to stay in session context for routine implementation work.

ExecPlans are the unit of feature-scale work for this project. Architectural decisions that outlive any single plan live in `docs/adr/`. Experiments referenced by Decision Logs live in `docs/experiments/`. Cross-plan retrospectives live in `docs/retrospectives/`. The plan directory is for plans, not for everything.

## What an ExecPlan is

A living document capturing one unit of feature-scale work. Written *before* execution begins, edited continuously *during* execution, archived *after* shipping. It is the single source of truth for: why this work, what it produces, what was decided along the way, what surprised us, and how it ended up.

ExecPlans are not specs handed down. The agent executing the plan also keeps it current. State that lives only in chat or only in git log cannot survive a fresh session. Where a feature has a spec (see "Spec-backed plans" below), the plan is the implementation contract beneath it: it cites the spec's requirement and scenario IDs and never restates them.

## File location and lifecycle

A new ExecPlan lives at `docs/exec-plans/active/NNNN-<slug>.md`, where `NNNN` is the next free four-digit number. When work ships, the file moves to `docs/exec-plans/completed/`. If cancelled or absorbed, it moves to `docs/exec-plans/archived/` with a final entry in Outcomes & Retrospective explaining why.

A plan is created when work is at least feature-sized: more than one commit, more than one logical step, or any work touching a Tier C path. One-line typo fixes do not need a plan. A new subcommand, a config schema change, a refactor across modules, anything user-visible: yes.

## Spec-backed plans

A plan may sit beneath a feature spec that lives in `docs/product-specs/<app>/<slug>.md`. The spec is authored and qualified outside the repo (against the spec-kit spec template, with its qualification checklist) and dropped in as a finished file, so no spec-kit command writes it. Spec-backed plans are recommended when the feature has user-observable behavior that a tester must be able to derive tests from without asking the author; they are optional otherwise. A plan without a spec is valid exactly as before, and every rule in this section is additive: it never changes the eight required sections or their numbering.

The layering rule is the one spec-kit uses. The spec says what users need and why, with numbered requirements (`FR-001`), prioritized user stories with Given/When/Then scenarios, measurable success criteria (`SC-001`), an explicit Out of Scope list and numbered Assumptions. It names no module, file path, schema or technology. The plan says how: architecture, File Scope, milestones, decisions. Principles that govern every feature live in the constitution (`.specify/memory/constitution.md`), which points at `docs/conventions/` and `docs/adr/` instead of copying them.

**Layout.** The ExecPlan stays the canonical file, so every tool that reads `docs/exec-plans/active/*.md` keeps working. Beside it sits a spec-kit feature directory of the same name. Two relative symlinks connect it: `plan.md` makes the ExecPlan the spec-kit plan, and `spec.md` points at the product spec, which stays the single copy of the requirements:

```
docs/product-specs/<app>/<slug>.md             the spec (persistent; may outlive and precede plans)
docs/exec-plans/active/NNNN-<slug>.md          the ExecPlan (canonical; this rubric)
docs/exec-plans/active/NNNN-<slug>/            the spec-kit feature directory
    plan.md -> ../NNNN-<slug>.md               symlink: the ExecPlan is the spec-kit plan
    spec.md -> ../../../product-specs/<app>/<slug>.md    symlink: the product spec
    research.md  data-model.md  quickstart.md  contracts/  checklists/requirements.md
```

Spec-kit commands find the directory through `SPECIFY_FEATURE_DIRECTORY` (or `feature_directory` in `.specify/feature.json`). The file and its directory move together between `active/`, `completed/` and `archived/`; both symlinks are relative and the directory stays at the same depth, so they survive the move. Create the ExecPlan from the plan-template override first, then the directory and symlinks (the script does all three), then run the commands; spec-kit skips its template copy when `plan.md` already exists. A spec has exactly one plan, for its whole life, including across lifecycle directories. Scope that grows after the plan exists is added to that plan's Milestones and logged in the Decision Log; it does not open a second plan. `scripts/new-execplan.sh <app> <slug>` creates the file, directory and symlinks, picks the next free number, and refuses when any plan already cites the spec. The product spec carries the `verification-status:` field and the `PRODUCT_SENSE.md` link that `docs/product-specs/index.md` requires.

**What each spec-kit command is for here.** `/speckit-constitution` runs once per project. `/speckit-clarify` runs on the dropped-in spec as an independent ambiguity pass; its answers are written back through the symlink into the product spec. `/speckit-plan` then fills Technical Context and Constitution Check, researches unknowns and writes the design artifacts. `/speckit-specify` is not used, because the spec arrives finished. `/speckit-tasks`, `/speckit-implement` and `/speckit-converge` are not used: milestones are the unit of work, the PEV loop replaces implement, and the Verifier replaces converge. No `tasks.md` is created, so there is one checkbox ledger (Progress) and not two. `/speckit-analyze` requires `tasks.md` and is therefore not used; spec-to-plan consistency is carried by the Traceability table in Milestones.

**Rules.**

- Run `/speckit-plan` once, before the first milestone starts. Afterwards the plan is edited directly and each change is logged in the Decision Log, because the command would otherwise rewrite sections the agent has been maintaining.
- The spec is qualified before planning starts: no `[NEEDS CLARIFICATION]` marker remains, and the qualification result is linked from Purpose. A spec change after planning begins is a Decision Log entry citing the spec path, followed by an update to the Traceability table; if it changes a CLI surface, config schema or on-disk format, it is Tier C as usual.
- `research.md` is evidence, not the log. Phase 0 decisions are summarized in the plan's Decision Log with `Source: <bundle>/research.md#<heading>`, reworded to pass the forbidden-phrase test.
- The spec never moves when a plan completes: plans archive, product specs persist. On completion the spec's `verification-status:` is updated to reflect what shipped.

## Required sections, in order

Empty sections are kept (with an italic note explaining the absence) rather than omitted, so the structure is recognizable to a fresh reader.

### 1. Purpose

One paragraph. Prose. What user-visible problem does this work solve, and why now? If you cannot write this paragraph without referring to internal architecture, the plan is too low-level — split it.

A spec-backed plan follows the paragraph with two lines: `**Spec:**` linking `docs/product-specs/<app>/<slug>.md`, and `**Spec qualification:**` naming the date and verdict recorded in `NNNN-<slug>/checklists/requirements.md`.

### 2. Big Picture

The architectural view. Which modules in `src/argus/` are touched. What is in scope. What is *deliberately* out of scope (this matters more than what is in). If the work has natural extensions you are choosing not to do, name them here.

For this CLI, also note: which subcommands the work introduces or modifies, what config surface it adds, what files on the user's filesystem it reads or writes.

A `**File Scope:**` block follows the Big Picture prose, declaring every file the plan expects to create or modify. Each line is a repo-relative path; globs (`**`, `*`) are allowed. If the plan does not yet know its full scope, it says so explicitly (`TBD — will be filled during execution`). This declaration feeds the collision detector: two active plans whose declared scopes intersect produce a structural-test failure, forcing the plans to negotiate before either proceeds.

Example:

```
**File Scope:**
- `src/argus/types/compiler_schemas.py` (new)
- `tests/test_compiler_schemas.py` (new)
- `src/argus/core/compiler/*.py` (new)
- `docs/conventions/layering.md` (read only)
```

Plans without a `**File Scope:**` block are flagged as needing one — the detection is advisory, not blocking, but the absence itself is reported.

A spec-backed plan adds three `###` subsections inside Big Picture, after the File Scope block, mirroring the spec-kit plan template:

- `### Technical Context` — one `Key: value` line each for language and version, primary dependencies, storage, testing, target platform, project type, performance goals, constraints and scale. A value that is unknown is resolved in `research.md` and logged, or, if it is a Tier C question, parked in Awaiting Steering. No `NEEDS CLARIFICATION` remains once the first milestone starts.
- `### Constitution Check` — each constitution gate with pass or fail and the convention or ADR it comes from. It is checked before research and again after design.
- `### Complexity Tracking` — present only when a gate fails and is justified: the violation, why it is needed, and the simpler alternative rejected.

The spec-kit "Project Structure" source tree is the File Scope block; it is not repeated.

### 3. Milestones

A numbered list. Each milestone is a coherent shippable unit, typically one to five commits. Each milestone has:

- A one-sentence description in imperative mood ("Add the `argus convert` subcommand").
- An `Acceptance Test:` line naming a runnable test (`tests/test_X.py::test_name`) that proves the milestone is done. The test exists by the time the milestone's checkbox flips. Untested milestones do not flip.
- An optional `Notes:` block for hints, gotchas, or dependencies on other milestones.

For a CLI, the typical Acceptance Test invokes the CLI as a subprocess via `subprocess.run([...])` and asserts on exit code and stdout/stderr. See `docs/conventions/verification-floor.md` for what counts.

Milestones are sized so the agent can complete one without exhausting context. If a milestone is too big, split it.

A spec-backed plan adds two things. Each milestone carries a `Satisfies:` line listing the `FR-` and `SC-` IDs it delivers (`Satisfies: none — <reason>` for pure infrastructure) and a `Scenarios:` line listing the Given/When/Then scenarios from the spec its Acceptance Test exercises. The test name or docstring cites at least one of those scenario IDs. Before the first milestone, a `### Traceability` table lists every `FR-` and `SC-` ID against the milestone that satisfies it and the Acceptance Test that proves it; an ID with no milestone, or a milestone citing an ID the spec does not define, is a plan defect. Per the promotion rule this check starts as documentation and moves to a structural test when it is first violated twice.

### 4. Progress

Checklist. The *only* mandatory-bullet section.

```
- [ ] M1: Add the convert subcommand  (created 2026-05-01)
- [x] M2: Add input format detection  (done 2026-05-02 14:30 PT)
- [ ] M3: Add streaming for large files  (in progress, started 2026-05-02 15:00 PT)
```

Each flip of `[ ]` to `[x]` is its own commit (see `commit-hygiene.md`). The PostToolUse hook will remind you. The Verifier subagent re-runs the Acceptance Test before the flip is final.

### 5. Decision Log

Every consequential decision gets an entry. "Consequential" means another reasonable agent could have made a different call, *and* the call affects something downstream. Naming a private helper is not consequential. Choosing `argparse` vs `typer` vs `click` is.

Entries are H3-headed (`### Decision: <one-line>`) and contain a Rationale shaped according to `docs/conventions/i-dont-know-protocol.md`:

- `Source: <URL or path:line>` — cited
- `Experiment: docs/experiments/<name>/` — empirical
- `Confidence: low` plus `Revisit: <milestone or date>` — explicit guess

Forbidden phrases ("standard approach", "best practice", etc.) are enforced by structural test.

If a decision is large enough to outlive this plan — for example, choosing the project's CLI framework, choosing the config file format, choosing the on-disk schema — promote it to an ADR in `docs/adr/` and reference the ADR from the Decision Log entry. ADRs persist; ExecPlans archive.

### 6. Surprises & Discoveries

Anything the plan did not predict. New constraints surfaced during work. Bugs in dependencies. Misunderstandings about an API. Things the next reader picking up this plan should know that they would not derive from the code.

This is also where the Verifier subagent records milestone-flip failures.

### 7. Awaiting Steering

Empty by default. Populated when the plan hits a Tier C decision and pauses for the human. Each entry names the question, the options under consideration, and the deadline by which a non-decision will be treated as one of the options. When the human resolves it, the entry is updated to start with `Awaiting Steering: resolved` (the PreToolUse hook keys on this string).

### 8. Outcomes & Retrospective

Written at completion or cancellation. What shipped vs. what was planned. What took longer than expected and why. What you would do differently. One paragraph minimum; no upper limit. The garbage-collector and doc-gardener skills periodically read these to learn patterns; treat the section as feedback into the harness.

If the plan surfaces patterns that recur across plans, write a cross-plan retrospective to `docs/retrospectives/YYYY-MM-<theme>.md` and link to it.

## Style rules

- **Prose over lists** outside Progress and Milestones. Bullets fragment thought; prose forces you to articulate the *why*. The two exceptions are sections where structure matters more than reasoning. A spec-backed plan adds four narrow ones: the Technical Context lines, the Constitution Check gates, the Complexity Tracking table and the Traceability table.
- **One fenced markdown block max** per file. ExecPlans are read inside other tools that may not handle nested fences gracefully.
- **Self-contained**. Every term of art used in the plan is defined either in the plan or in a linked file. Assume the next reader is a fresh agent or a fresh human with no chat-transcript memory.
- **Edited during execution**, not just at start and end. The Decision Log and Surprises sections grow as work proceeds. Plans untouched for days are suspicious; the doc-gardener flags them.
- **Filename includes a slug**, not just a number. `0023-add-convert-subcommand.md`, not `0023.md`.

## What an ExecPlan is not

- **Not an ADR**. Architectural decisions that outlive a single feature go in `docs/adr/`. The plan's Decision Log can reference an ADR, but doesn't replace one.
- **Not a substitute for code review**. The plan tracks decisions and progress; the Acceptance Tests prove correctness.
- **Not a status report for the human**. The human reads commit messages and Progress checkboxes for status. The plan's audience is the *next agent that picks it up*, which may be a fresh session of yourself.
- **Not a spec**. A spec states what users need and how success is measured, in technology-agnostic terms. The plan cites its IDs and decides how to build it; requirement text is never copied into the plan.
- **Not write-once**. If the plan turns out wrong about scope or approach, edit it. Mark the change in Decision Log with rationale. Do not invent a new plan to escape an old one's commitments.

## How a session uses an ExecPlan

The session runs each milestone through the PEV loop (`docs/conventions/pev-loop.md`), the atomic control primitive of this repository:

1. **Plan:** Read the most recent active plan end-to-end. Read Surprises & Discoveries first. Identify the next unflipped milestone. Read its Acceptance Test. If the plan is spec-backed, read the milestone's cited scenarios and the spec's Assumptions first, and cite the scenario ID in the test. If the test does not exist, create it first, in its own commit. If the milestone has constraint fields (`Allowed Reads`, `Allowed Writes`, `Requires`, `Risk Tier`), verify them. If the milestone touches a Tier C path, add to Awaiting Steering and end the session.

2. **Execute:** Implement against the test (subagent A). Commit when the test passes, with `Plan:` and `Decision:` trailers. Run structural tests before proceeding — including the test-first gate (`.claude/tests/test_test_first_gate.py`). Log any deviations as implementation notes (`docs/conventions/implementation-notes.md`). Add consequential decisions to the Decision Log. If architectural, promote to an ADR.

3. **Verify:** Subagent B runs the Acceptance Test in a clean checkout, designs edge cases, and returns CONFIRMED or REJECTED. On CONFIRMED, the Verifier writes "verified at SHA \<sha\>" and the checkbox flips in its own commit — the adversarial verification gate (`.claude/tests/test_adversarial_verification_gate.py`) enforces this. On REJECTED, the autonomous repair loop reads B's structured notes, classifies the failure (mechanical/semantic/constraint-violation), and decides the next action — retry, update constraints, or add a human-todo entry.

No checkbox flips without a CONFIRMED verdict. No implementation begins without a failing test. Every PEV iteration leaves a commit trail.

## When this rubric is wrong

The rubric is itself documentation. If you find that the structure here gets in the way more than it helps, flag it as a Surprise in the affected ExecPlan and propose a rubric change. The doc-gardener will surface the proposal. Subject to the same promotion rule as other rules.

Last reviewed: 2026-07-20
