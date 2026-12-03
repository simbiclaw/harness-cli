# NNNN — <Feature title>

## 1. Purpose

<One paragraph, prose: the user-visible problem and why now. No internal architecture.>

**Spec:** [`docs/product-specs/<app>/<slug>.md`](../../product-specs/<app>/<slug>.md)
**Spec qualification:** <YYYY-MM-DD, verdict, link to `NNNN-<slug>/checklists/requirements.md`>

## 2. Big Picture

<Architecture in prose: which modules in `src/argus/` are touched, what is in scope, what is deliberately out of scope, any natural extensions not being done. For this CLI also note subcommands introduced or modified, config surface added, and files read or written on the user's filesystem. Cite spec requirement IDs; do not restate them.>

**File Scope:**
- `<repo-relative path>` (new)
- `<repo-relative path>` (read only)

### Technical Context

Language/Version: <e.g. Python 3.12, or NEEDS CLARIFICATION>
Primary Dependencies: <or NEEDS CLARIFICATION>
Storage: <files, or N/A>
Testing: <e.g. pytest, or NEEDS CLARIFICATION>
Target Platform: <or NEEDS CLARIFICATION>
Project Type: <e.g. cli, or NEEDS CLARIFICATION>
Performance Goals: <cite the SC- IDs that set them, or N/A>
Constraints: <or NEEDS CLARIFICATION>
Scale/Scope: <or NEEDS CLARIFICATION>

### Constitution Check

*Gate: passes before research, re-checked after design. One line per gate: pass or fail, and the convention or ADR it comes from.*

<gate> — <pass | fail> — <docs/conventions/... or docs/adr/...>

## 3. Milestones

### Traceability

| ID | Milestone | Acceptance Test |
|:---|:----------|:----------------|
| FR-001 | M1 | `tests/test_<x>.py::test_<scenario>` |
| SC-001 | M1 | `tests/test_<x>.py::test_<scenario>` |

### M1 — <Imperative one-sentence description>
`Acceptance Test:` `tests/test_<x>.py::test_<scenario_id>_<name>`
Satisfies: FR-001, SC-001
Scenarios: US1-AS1
Notes: <hints, gotchas, dependencies on other milestones>

## 4. Progress

- [ ] M1: <title>  (created YYYY-MM-DD)

## 5. Decision Log

*No decisions yet. Entries use `### Decision: <one-line>` with a `Source:`, `Experiment:` or `Confidence: low` plus `Revisit:` rationale. Summarize Phase 0 findings from `NNNN-<slug>/research.md` here with `Source:` pointing at the heading.*

## 6. Surprises & Discoveries

*None yet.*

## 7. Awaiting Steering

*Empty. Tier C questions, including any unknown from Technical Context that is a Tier C matter, go here with options and a default-if-not-decided deadline.*

## 8. Outcomes & Retrospective

*Written at completion or cancellation.*
