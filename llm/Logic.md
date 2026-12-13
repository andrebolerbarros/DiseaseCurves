# Logic of the `llm/` folder

> **Status: implemented 2026-11-09.** This file records *why* the structure is the way it is, so that André, any AI and any future edit of the template stay consistent. It is not read at session start; `A0_Context.md` is.
> Decisions in section 11 were confirmed by André (2026-11-09, "use your defaults"). Items marked **[default]** below are among them.

## 1. Purpose

`llm/` is the single place where André and any AI (Claude, Codex, Gemini, ...) coordinate on a project: what to do, what is open, what happened. It holds *working state and rules for AI collaboration*, not human-facing documentation (`docs/`) and not analysis code (`workflow/`).

## 2. Location: `llm/` at the repo root

- **Inside the repo, not in the folder above it.** The plan, inbox and logs are the project's history. The workflow relies on one commit per step and `git revert`; files outside the repo are not versioned and are lost on any clone (cluster, collaborator).
- **Not shared across projects.** The folder above the repo (`D02_GithubRepos`) holds several repositories; one shared inbox or log would mix their state.
- **Tool-neutral name.** `CLAUDE.md` (and later `AGENTS.md`, `GEMINI.md`) are one-line pointers to `llm/A0_Context.md`. Nothing tool-specific lives in `llm/`.
- **Generic rules travel with the template.** The guides are copied into each project so a project is self-contained and reproducible. Updating a rule means a deliberate sync from the template. A shared user-level folder for rules that must change everywhere at once is possible but **not planned** (open decision 4).
- **Agents.** Claude Code only discovers agents in `.claude/agents/`, so they stay there. If a tool-neutral master is wanted, it lives in `llm/agents/` and `.claude/agents/` holds a plain copy (no symlinks: unreliable on Windows/OneDrive).

## 3. Layout

```
llm/
  A0_Context.md       entry point, read by every session (short)
  A1_Plan/
    A1a_Plan.md       the plan (strategy + per-step Logic and Implementation)
    A1b_Inbox.md      Summary, André's requests, open issues (3.1 Q, 3.2 plan review, 3.3 code review)
    A1c_Backlog.md    parked open issues (not read at session start)
  A3_Logs.md          one entry per session, append-only
  A4_Guides/          A4a General, A4b Notebooks, A4c Cluster, A4d Reviews (issue format)
  X_Skills/           reusable Claude Code skills (e.g. orch-review)
  Z_Notes/            brainstorming, option comparisons (not binding)
  Logic.md            this file
```

The review files (A2a plan review, A2c code review) **no longer exist**: their content lives in the inbox (section 5). The `A2` number stays unused.

## 4. Roles of the documents

| File | Content | Written by |
|---|---|---|
| `A0_Context.md` | project summary, document map, order of work, AI role, logging template | André; rarely changes |
| `A1b_Inbox.md` | where we are, step status, requests, open issues | André (requests, `approved`); AI (rest) |
| `A1c_Backlog.md` | open issues parked for age | AI, at session end |
| `A1a_Plan.md` | context, datasets, general strategy; per step *Logic* (aim, approach, decisions) and *Implementation* (workflow, I/O, files, technical choices) | André + AI in discussion |
| `A3_Logs.md` | what each session did, with commit and next step | every session |
| `A4_Guides/` | coding, notebook, cluster rules; issue/review format | André |
| `X_Skills/` | reusable skills, installable in other projects | André + AI |
| `Z_Notes/` | non-binding thinking | planning chats |

Principle: `A0_Context.md` stays short because every session and agent reads it; everything else is read only when the task needs it.

## 5. Issues: one inbox, three sources

Before: AI questions in the inbox, plan review in one file, code review in another, three places to check. Now everything open sits in `A1b_Inbox.md` §3:

```
## 1. Summary          where we are, step table, counts (Q / Plan / Code / Backlog)
## 2. Requests         André, R<n>
## 3. Open issues
### 3.1 Questions      Q<n>, AI questions and problems
### 3.2 Plan review    run line; 1 General (A-D); 2 Steps (S<n>: A-E)
### 3.3 Code review    run line; Notebooks / Functions / Scripts, per file, parts A-D
```

The review subsections keep the structure and parts of the old review files. Entries all share one format:

```
* <ID> (YYYY-MM-DD): the problem in 2-3 sentences.
  - **Priority:** High | Moderate | Light      (optional on Q)
  - **Status:** Open
  - **Resolution:** what was changed (+ commit)
  - **Feedback:**
    A: ...   (André)
    C: ...   (AI)
```

Rules:
- `Status` is `Open` or `Solved`. **A Solved entry is removed**; its reference and resolution go into the `A3_Logs.md` entry of that session. An issue André decides not to act on is removed the same way, with the reason as resolution.
- IDs are never reused within their section.
- **Headings only when there is an entry.** A reviewer creates a part heading when it has something to say and deletes it with the last entry. No empty A-E skeletons; the inbox shows only live problems.
- **Run lines** (`YYYY-MM-DD · reviewer (model) · file @ commit · scope`) stay at the top of 3.2 and 3.3. A reviewer raises issues only on what changed since its last run line and does not re-raise anything Open, **including entries in the backlog**.
- **Code review stubs [default].** A new notebook, function file or sbatch gets a one-line stub in 3.3 (`not yet reviewed`) as the build-to-review queue. `D - Review limitations` is a plain note (no Priority, no Status), rewritten each run, filled in only after a review.
- **References** [default]: `Q2`, `P#S1-B1` (plan review, step 1, part B), `P#G-B1` (plan, general, part B), `C#01_qc.qmd-A1` (code review, file, part A). The Summary's "Open items" column lists them.
- The orchestrator routes High and Moderate code issues back to the builders.

## 6. Backlog

Purpose: keep `A1b_Inbox.md` cheap to read without deleting anything. `A1c_Backlog.md` holds *open but parked* issues. It is not an archive: Solved entries are removed everywhere.

- **Age** is counted from the last `A:` / `C:` line, or from the creation date if there has been no dialogue. [default: **7 days**; André proposed 2 days, which I advised against because weekends and irregular sessions would park issues before they are seen. Open decision 2.]
- **Never parked:** `Priority: High`; issues where the AI is waiting on André and the issue blocks a step; `Q` entries citing an open request (`from R<n>`).
- **Who moves:** the AI, at the end of a session, as part of the logging routine (nothing runs on a timer). The move is logged in `A3_Logs.md`.
- **Entries keep their ID, format and reference** so they can be pulled back and so reviewers can find them.
- **Stays visible:** the Summary shows `Backlog: <n>`. When a step goes back to `draft` or is about to be approved, the AI lists backlog entries that touch that step.
- **Reading:** not read at session start. A reviewer searches it for its own scope (file or step) before raising an issue; it does not read it whole.

## 7. Reading discipline (token cost)

The inbox is read in every session, so it must stay small.
1. Every session reads `A0_Context.md`, then in `A1b_Inbox.md` only §1 and §2.
2. §3.1-3.3 are read only when the task touches them; a reviewer reads only its own subsection and writes only there.
3. Solved entries are removed; before logging, the AI checks that nothing it fixed this session is still marked Open.
4. If §3 exceeds about 15 open entries, the AI says so in *Where we are*. With the backlog this is a signal to work through or drop issues, not a reason to read less.

## 8. Session routine

- **Start:** read `A0_Context.md`; read `A1b_Inbox.md` §1-2; act on requests (done → remove; problem → remove it and open a `Q` citing `from R<n>`). Questions for André go to the inbox, never only to chat.
- **Work:** plan in `A1a_Plan.md`; steps are `draft` → `approved` (André only) → `implemented`; `dropped` with a reason. A change to an implemented step's plan sets it back to `draft`.
- **End:** update Summary (Where we are, step table, counts); move aged entries to the backlog; remove solved entries; append to `A3_Logs.md` (never edit past entries); commit.

## 9. AI role (unchanged by the restructuring)

- Build, do not run: agents write code and docs; André runs analyses, renders notebooks, submits jobs.
- Science is André's call: exclusions, models, contrasts, thresholds. Agents may add `proposed` decisions; only André sets `confirmed` and `approved`.
- Git: work on `main`, one commit per step (`S<n>: <what>`), never push; undo with `git revert`.

## 10. Migration (done 2026-11-09)

Three commits: pure `git mv`; merge of reviews into the inbox plus backlog and rewritten issue format; reference, agent and pointer updates. Past entries in `A3_Logs.md` keep their old paths. Projects created from the template earlier keep the old layout until synced by hand. The reviewer agents have not yet been run on the new format; expect one round of tuning.

## 11. Decisions (confirmed 2026-11-09)

1. **Numeric prefixes `A0`-`A4`: kept** (short references, fixed reading order). `A1b_Inbox.md` absorbed the former A2a/A2c; `A2_Reviews/` is removed and the number stays unused.
2. **Backlog threshold: 7 days** from last activity (André's 2-day idea retained as the mechanism, threshold lengthened).
3. **Code-review stubs** stay in inbox §3.3.
4. **Shared user-level rules folder:** not planned.
5. **Agents:** stay in `.claude/agents/` only; no master in `llm/agents/`.
6. **Reference names:** `Q2`, `P#S1-B1`, `P#G-B1`, `C#01_qc.qmd-A1`.


## 12. This project (DiseaseCurves, set up 2026-12-13)

- The folder is `llm/` (no dot), as in the other projects.
- No `A4c_Cluster.md` (runs locally), no `.claude/agents/` and no `X_Skills/` for now. Where this file mentions agents or reviewers, any AI session does that role when André asks.
