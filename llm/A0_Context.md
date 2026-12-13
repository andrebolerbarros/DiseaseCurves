# DiseaseCurves - Context

> Imported by `CLAUDE.md` (and pointed to by `AGENTS.md`): every AI session reads this file, so it stays short. Details live in the files below; the reasons behind the layout are in `Logic.md`.

## Project

- **Summary:** Mathematical models of disease trajectories in a murine (CLP) sepsis model: temperature, weight and glucose, later pathogen load and immune cells; survivor vs non-survivor dynamics; Bayesian estimation and, ideally, outcome prediction. R, Quarto, Stan.
- **State:** pipeline written (2026-02, by Claude) but never run end to end; simulated data only.
- **Owner:** André S. Barros · personal project, no requester or deadline · runs locally (no cluster)
- **Repository:** GitHub `andrebolerbarros/DiseaseCurves`

## Documents (read only what your task needs)

| File | Content | Who writes |
|---|---|---|
| `A1_Plan/A1a_Plan.md` | Context, datasets, general strategy; per step **A - Logic** (aim, approach, decisions) and **B - Implementation** (workflow, inputs/outputs, files, technical choices) | André + AI in discussion |
| `A1_Plan/A1b_Inbox.md` | **Read §1-2 first, every session.** §1 Summary, §2 André's requests (`R<n>`), §3 open issues: 3.1 questions (`Q<n>`), 3.2 plan review, 3.3 code review | André (requests, `approved`, answers); AI (rest) |
| `A1_Plan/A1c_Backlog.md` | Open issues parked after 7 idle days. Not read at session start | AI, at session end |
| `A3_Logs.md` | One entry per session | every session, at the end |
| `A4_Guides/A4a_General.md` | Coding rules for everything | André |
| `A4_Guides/A4b_Notebooks.md` | Notebook rules, report guide, notebook skeleton | André |
| `A4_Guides/A4d_Reviews.md` | Issue and review format for inbox §3 | André |
| `Z_Notes/` | Brainstorming notes, option comparisons (not binding) | planning chats |
| `Logic.md` | Why this folder is organised this way | André + AI |

Human-facing project docs (`README.md`, `workflow/WORKFLOW.md`, the `*Summary.md` files) stay where they are. Where they disagree with the code, raise a `Q`. Do not edit `llm/Z_Notes/2026-02_original_prompt.md` (the original prompt, moved from `docs/00_AI_Generated/PromptSummary.md` on 2026-12-13).

## Order of work

0. **Every session starts with A1b §1-2:** act on André's requests (§2). Done → remove the request. Problem → remove it and open a `Q<n>` in §3.1 citing `from R<n>`. Questions for André also go to §3.1, never only in chat. Read §3.1-3.3 only when your task touches them.
1. **Plan:** discuss A1a with André (general strategy, then each step's Logic, then Implementation; max 3 rounds per step, remaining doubts → Known limitations). Steps stay `draft` in the A1b Summary.
2. **Review (when André asks):** plan review → §3.2, code review → §3.3, in the A4d format.
3. **Build:** André sets a step to `approved`; the AI builds it and sets it to `implemented`. Every new or changed notebook, function file or script gets a `not yet reviewed` stub in §3.3.
4. **Changes:** when an implemented step's A1a section changes, set it back to `draft`; it is rebuilt once André approves it again.

## AI role

- **Build, don't run.** The AI writes code and docs; it never runs analyses, renders notebooks or fits models. André does. Allowed checks are listed in A4a.
- **Science is André's call.** Exclusions, model/design, priors, thresholds → stop and ask. The AI may add a `proposed` decision to a step's A - Logic; only André sets `confirmed`.
- **Git:** work on `main`, one commit per step (`S<n>: <what>`), never push. A bad step is undone with `git revert <commit>`.

## Logging (end of every session)

1. Remove entries solved this session from A1b §3 (and from A1c); none you fixed may still be `Open`.
2. Park entries with no `A:`/`C:` line for 7 days in `A1c_Backlog.md` (never High, never one blocking on André).
3. Update the A1b Summary (**Where we are**, the Open counts, step table). If §3 holds more than ~15 open entries, say so.
4. Append to `A3_Logs.md` (never edit past entries). Entries removed or parked this session are listed under **Changes** with their resolution:

```
## YYYY-MM-DD - [Title]
- **Type:** chat | code
- **LLM:** [model]
- **Link:** [conversation URL, or "—"]
- **Request:** [one-line summary]
- **Changes:** [files created/modified, decisions proposed/made]
- **Commit:** [hash, or "uncommitted"]
- **Next:** [where the next session should start]
```
