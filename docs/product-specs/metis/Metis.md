# Metis — Business Diagnosis

## Problem

Customer voice is not converted into business intelligence. Product defects, process bottlenecks, market trends, and competitive intelligence lie buried in millions of calls but lack systematic extraction. Business analysts, product managers, and marketing teams depend on fragmented feedback channels, missing the opportunity to make data-driven decisions.

## Product Goal

Automatically mine customer needs, market trends, and product issues from calls, driving an automated discovery-to-fix loop:

```
AI Triage → Jira → Human Review → Code Fix → Deploy → Verify
```

Auto-created tickets with severity scores, sample logs, and suggested investigations. The triage system finds a bug, creates a ticket, surfaces the diagnosis, and assigns it to the right person (via Jira). A coding agent (Claude Code) makes the PR.

## Target Users

- **Business Analysts, Product Managers, Marketing**: Mine customer needs, market trends, and product issues from call data to support strategic decision-making.
