# Companion to process-derivation-pipeline-spec-v6 — scoring contract and evidence anchoring

**Status:** draft companion, 2026-10-19. The complete definition of an Item's score is an **open question** (§2.2); the evidence-maturity summary in §3 is provisional where the anchoring audit marks the evidence provisional, unwired, or name/family-level.
**Companions:** `process-derivation-pipeline-spec-v6.html` (kernel) · `docs/product-specs/argus/Argus.md` (product contract) · `docs/exec-plans/active/9008-notes/anchoring-audit-2026-10-19.md` (evidence anchoring).
**Precedence:** v6 governs the kernel (I1–I12, Instrument → Grader → Coach, schemas, T-series). This companion governs the **product scoring contract** and the recorded rulings v6's kernel text does not yet encode. Where this companion and v6 disagree, this companion is the later statement; where it is silent, v6 governs.

---

## 0. Why this companion exists

v6 rev. 6 defines the roles and the Coach lane, but its kernel text still carries forms that differ from the product contract:

| v6 text | What it carries | The product contract |
|---|---|---|
| §5 `score()` | deduction from `rubric.weight(anchor_node)`; empty findings → `raw 1.0` | Each Item is scored 1–10; the complete definition of that score is an **open question** (§2.2). This companion takes no position on the mechanism. |
| §6 | Cohen's κ / τ = 0.8 | The agreement statistic is quadratic-weighted κ, gated on the CI's lower bound with MAE ≤ δ (§5). |
| D14/D15 | one INTENTS Provider at a git-SHA epoch | The product reads **two fact channels from audio2tree**: its label table (read-only, row-pinned) and its INTENTS tree (epoch-pinned) (§4). |
| §9.5 Q2 | "the product spec says 12 acoustic indicators" | 13 indicators (formant-movement added) (§1.4). |

The reverse gap — Argus.md has not yet absorbed rev. 6's roles (Instrument / Coach / I9–I12) — is **not** this document's scope; that is an Argus.md update.

---

## 1. Conflict reconciliation

| # | Conflict | v6 | Product contract | Status |
|---|---|---|---|---|
| 1.1 | **Item-score definition** | `raw = score(facts, rubric)`, deduction; empty findings → `raw 1.0` | Each Item is scored 1–10; the complete definition is not settled | **Open question (§2.2); not reconciled** |
| 1.2 | Agreement statistic | Cohen's κ / τ = 0.8; field `kappa` | Quadratic-weighted κ, CI lower bound, MAE ≤ δ | **Adopted as the statistic**; operationalization contingent on the Item-score definition (open, §2.2 / Q4); v6 §6/§3.6 superseded (§5) |
| 1.3 | Fact channel | one INTENTS Provider | audio2tree's two channels | **Adopted** (§4) |
| 1.4 | Acoustic indicator count | Q2 says product spec = 12 | 13 | **Adopted** (formant-movement) |
| 1.5 | Item count | 25 (6/7 deferred) | 25 (6/7 deferred) | no conflict |

---

## 2. Product scoring contract

### 2.1 Four dimensions and the Item map

| Dimension | Weight | Items |
|---|---|---|
| **Procedural Accuracy** (流程准确性) | 2× | item-1–5 · item-27 ＋ item-9 (acoustic half) |
| **Empathy & Tone** (共情与语气) | 3× | item-8 · item-10–14 · item-22 · item-26 ＋ item-9 (empathy half) |
| **Problem Resolution** (问题解决) | 3× | item-15–19 · item-23–25 ＋ item-26 (vigilance half) |
| **Proactive Value** (主动价值) | 1× | item-20 · item-21 |

Cross-axis Items: item-9 (acoustic half → Procedural; pace half → Empathy), item-15 (primary Problem Resolution; secondary Empathy), item-26 (primary Empathy; vigilance half → Problem Resolution). Their dimension weights are **open (Q6 in §9)**. If two dimensions fail independently on the same segment, both are docked.

### 2.2 Open question — the complete definition of an Item's score

- The product contract states that each Item is scored on a **1–10** scale, and that a dimension is the average of its applicable Items. The **complete definition** of how an Item arrives at its 1–10 value — which evidence, which rule, which authority — is **not settled**.
- This companion does **not** adopt a mechanism, a default, or a fallback. It records the question for public discussion.
- The question covers every Item, in both of audio2tree's channels. §3 describes which evidence is item-anchored; it does not settle how that evidence becomes a score.
- No candidate mechanism is assumed here. Candidates and their consequences are to be discussed separately; this document takes no position.
- Whether an Item-level anchor plus call data is sufficient to produce a score, or additional conditions apply, is part of this question (Q5 in §9).
- **Owner:** human / public discussion. **Decide by:** before the first scoring implementation.

### 2.3 Dimension and total

- **Dimension score = average of applicable Items.** `NA` Items are excluded. Half-Item accounting is **not settled** for cross-axis Items: item-9's two halves are 0.5 each, but item-15's secondary Empathy axis and item-26's Empathy/vigilance split are open (Q6 in §9). A dimension with no applicable Items (all NA) is also open (Q7).
- **Total = (Empathy×3 + Resolution×3 + Procedure×2 + Proactive×1) ÷ 9.**
- **PASS ≥ 7.5.** Problem Resolution < 7 ⇒ escalate to human QA regardless of total; any dimension < 6 cannot be carried by the total.
- **Open — missing evidence.** `NA` here means the Item does not apply; it is not the same as an applicable Item whose evidence is missing. What happens in the missing-evidence case — the dimension is unscorable and the call routes to a human, or the remaining Items are averaged — is **not settled** (Q1/Q2 in §9). This section does not choose.

### 2.4 Scale relation

v6's `raw` / `adjusted` are 0–1; the product score is 1–10. The exact relation between the two is part of the open question in §2.2; this companion does not fix it.

---

## 3. Evidence anchoring — what the product can rely on

The 2026-10-19 audit asked a product question: for each Item, is there evidence that is actually tied to that Item? The answer is uneven, and that unevenness is the design constraint.

**Three evidence classes.** audio2tree supplies three kinds of evidence:

| Class | What it is | Item-level anchoring |
|---|---|---|
| Predicates | 18 counting predicates over the call | all 18 have an Item anchor; `extracted` / `ruled` can be used as standalone observations (whether they are sufficient to score is Q5), `provisional` only corroborates or routes to a human |
| Labels | 26 attitude/behaviour dimensions | 5 fully anchored; 6 name-level; 14 family-level (4 of them placeholders); 1 item-9-only |
| Indicators | 13 acoustic measurements | no embedded Item anchor by design; only 2 have Item consumers (both item-9); two more are consumed semantically, and the rest have no Item-level consumer |

**What this means for the product.** An Item has usable evidence only when two things hold: an Item-level anchor exists, and the evidence is present for this call. Where the anchor is name-level, family-level, a placeholder, or absent, the product must route the Item to a human rather than infer a score from loosely related evidence. Tree-channel evidence in the S01 phrase family is excluded until the compiler's polarity repair lands. Whether an Item with usable evidence is sufficient to produce a score is part of §2.2 (Q5); this section does not decide it. The audit keeps the layer-by-layer detail; this companion keeps only the counts that make the design constraint visible.

**Data availability is a separate axis.** Anchoring maturity says the schema link exists; it does not say the data exists for our calls. audio2tree's label table has 7,924 rows dated `20260914–23`; our corpus is 718 calls, all `20260626` — the measured intersection is 0. So the label channel is data-empty for our corpus until June rows land, and Items 1–14 have no label-channel data for our corpus today even where the anchor is present. The tree channel depends on the tree epoch covering the call.

**The design conclusion.** The product must expose this unevenness rather than hide it: Items with usable evidence are candidates for evaluation; Items without it go to a human. How usable evidence becomes a 1–10 Item score, and whether an anchored Item with data is sufficient to score, remain open (§2.2, Q5).

---

## 4. audio2tree — the two fact channels

**audio2tree** is the upstream producer of the evidence Argus reads. It supplies two channels:

- the **label channel** — a per-call QA table, read-only, row-pinned, producing facts for Items 1–14;
- the **tree channel** — the INTENTS tree, epoch-pinned, producing facts for Items 15–27.

Argus consumes both read-only; it never writes either. The open question in §2.2 is independent of which channel supplies the evidence.

### 4.1 The label channel (QA table)

- The label table is **read-only** for Argus and is the production channel for Items 1–14.
- Each row is pinned by audio2tree's row contract: the calibration, logic-version, threshold-snapshot and trust references travel with the row; the exact field names are the producer's contract.
- Argus reads the row-level references; it never writes the table and never reads audio from it.

### 4.2 The tree channel (INTENTS tree)

- The tree-channel facts live in the INTENTS tree, epoch-pinned (`intents_sha`), and are the production channel for Items 15–27.
- audio2tree's tree-channel evidence mapping wires each Item to its evidence; judge-type evidence left unwired falls to the residue path and never produces a score.

### 4.3 Channel rule and replay

- **Production vs consumption is open.** The recorded rule is that the channel follows the instrument that serves the dimension, not the Item number. How that rule relates to the production split (label channel 1–14, tree channel 15–27) — in particular, whether the tree channel consumes label-channel results, and whether every dimension draws on both — is **open (Q3 in §9)**. This companion takes no position.
- The replay hash includes the tree epoch and the label-channel row pin.
- Landing the label-channel facts is audio2tree's job; reading them is Argus's.

---

## 5. Agreement instrument (A10)

- Per criterion, **quadratic-weighted κ** between Argus's and the human's graded Item scores.
- Gate on the **confidence interval's lower bound**; require **MAE ≤ δ** as well. Never gate on the dimension-weighted total.
- Field names: `method` / `ci_lower_bound_min` / `mae_max` / `agreement_sample_plan` / `current_agreement` (`escape_*` unchanged).
- The human side scores before seeing any machine verdict; applicability is recorded independently and blind.
- This instrument presumes an Item-level graded score; the complete definition of that score is the open question in §2.2.

---

## 6. What v6 already covers (no change)

I1–I7, corroboration weights, coverage/escape split, no-write-path (the report record is the one write path), Instrument → Grader → Coach, I8–I12, the Coach lane, T0–T7. This companion does not restate them.

---

## 7. Open items and dependencies

| Item | Status | Owner |
|---|---|---|
| **Complete definition of an Item's score** | **open** — see §2.2; no mechanism assumed | human / public discussion |
| Label-channel evidence availability for our corpus | absent; zero overlap with our calls | audio2tree |
| Tree-channel evidence availability | tree epoch must cover our calls | audio2tree |
| Label-channel row-contract field names | the producer's contract; Argus-side naming to confirm | audio2tree + Argus |
| Label-channel mapping for Items 1–14 | not yet produced | audio2tree |
| Name-level label Item+signal anchoring | name-level only | audio2tree |
| Family-level label per-Item registration | family-level only | audio2tree / curation |
| S01 polarity | the compiler's pending repair; S01 evidence excluded until it lands | compiler |
| Product-logic open questions (Q1–Q7) | open — see §9; no adopted answer | human / public discussion |
| T-plan | author after this companion is accepted; depends on the 9031 milestones | next plan slot |

---

## 8. Conformance checklist

| Product claim | v6 location | Companion section | Status |
|---|---|---|---|
| Four dimensions, weights 3/3/2/1 | — (v6 does not define) | §2.1 | added |
| 25 Items (6/7 deferred) | D23 note | §1.5 | aligned |
| Complete Item-score definition | §5 (deduction) | §2.2 | **open question** |
| Dimension average, NA, half-Items | — | §2.3 | added; cross-axis weighting open (Q6), all-NA open (Q7) |
| Total ÷ 9, PASS 7.5, Resolution <7 | — | §2.3 | added |
| Quadratic-weighted κ | §6 (Cohen) | §5 / §1.2 | adopted as the statistic; operationalization open (Q4) |
| audio2tree's two channels (label table + tree) | D14/D15 (tree only) | §4 / §1.3 | added |
| 13 acoustic indicators | Q2 (stale 12) | §1.4 / §3 | adopted |
| Evidence anchoring | — | §3 | added from the 2026-10-19 audit |
| Product-logic open questions (Q1–Q7) | — | §9 | open |

---

## 9. Open questions (product logic)

These are the points this companion deliberately does not decide. Each is for public discussion; none has an adopted answer here.

| # | Question | Why it is open | What it would change |
|---|---|---|---|
| Q1 | When an applicable Item has no usable evidence, does the dimension produce a score (e.g., average the remaining Items) or no score (route the call to a human)? | §2.3 defines the average but not the missing-evidence case; averaging the rest would be a partial input. | §2.3, routing, PASS line |
| Q2 | How should `NA` (the Item does not apply) and "no usable evidence" (the Item applies, evidence missing) be distinguished in the arithmetic and routing? | The text excludes NA but does not define the missing-evidence case. | §2.3, §3 |
| Q3 | How do production and consumption divide across audio2tree's two channels — does the tree channel consume label-channel results, and does every dimension draw on both? | §4 records production by Item number (1–14 / 15–27) and a "channel follows the dimension" rule; their interaction is not settled. | §4.3, §2.1 |
| Q4 | Can the A10 agreement instrument be operationalized before the Item-score definition (§2.2) is settled? | A10 presumes graded Item scores; §2.2 says the complete definition is open. | §5, §1.2, §8 |
| Q5 | Is an Item-level anchor plus call data sufficient to produce a score, or are additional conditions required? | §3 separates anchoring maturity from data availability; sufficiency is not defined. | §3, §2.2 |
| Q6 | How are cross-axis Items weighted across dimensions — does item-15's secondary Empathy axis contribute, and is item-26 full in Empathy plus half in Resolution (1.5 total) or split 0.5/0.5? | §2.1's Item map and §2.3's half-Item sentence do not agree for item-15/item-26. | §2.1, §2.3, dimension totals |
| Q7 | What happens when a dimension has no applicable Items (all NA) — no score and route to a human, or another rule? | §2.3 averages applicable Items; a zero denominator is undefined. | §2.3, routing, PASS line |

---

**Sources:** `docs/retrospectives/process-derivation-pipeline-spec-v6.html` · `docs/product-specs/argus/Argus.md` · `docs/exec-plans/active/9031-argus-derivation-pipeline.md` (recorded rulings) · `docs/exec-plans/active/9008-notes/anchoring-audit-2026-10-19.md`.
