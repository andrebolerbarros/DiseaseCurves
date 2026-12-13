# Issue and review format - DiseaseCurves

For every reviewer and every session that writes issues. All open issues live in `A1_Plan/A1b_Inbox.md` §3; parked ones in `A1_Plan/A1c_Backlog.md`.

| Subsection | Holds | Written by | Parts |
|---|---|---|---|
| §3.1 Questions | AI questions and problems (`Q<n>`) | any AI session | none |
| §3.2 Plan review | review of `A1a_Plan.md` (logic + implementation) | session asked for a plan review | **1 - General strategy:** A - Logic · B - Decision rules · C - Constraints · D - Optimizations. **2 - Stepwise strategy:** one `S<n>` per step with A - Approach · B - Decisions · C - Workflow · D - Technical choices · E - Optimization |
| §3.3 Code review | notebooks, functions (+ tests), scripts and Stan models; rendered reports | session asked for a code or report review | Notebooks, Functions, Scripts; one heading per file with its step and review state; parts A - Content (logic, outputs, parameters, test coverage) · B - Text · C - Limitations & Optimizations · D - Review limitations |

## Common rules

- **Read §1 for context and only your own subsection** of §3; write only in your subsection, plus your own count on the `Open:` line of the Summary. The closing session of a work session updates the other counts.
- **Which guides:** function files and tests → A4a; notebooks → A4a + A4b; scripts and Stan models → A4a. If an allowed check needs a tool that is not on PATH (e.g. `Rscript`), call it by its full path when it is installed; if it cannot run at all, say so under D - Review limitations.
- **Run line:** one line directly under the `### 3.x` heading, above everything else in the subsection (comments, stubs, headings), replaced at each run (earlier runs are in git and the A3 log): `YYYY-MM-DD · <reviewer> (<model>) · @ <commit> · scope`. Scope is `General, S1–S3` for plan review and `files: a, b` for code review; `<model>` is the model that did the review.
- **Before reviewing:** read your subsection and your last run line; raise issues only for what changed since that commit (`git diff <commit> -- <files>`); a first review, or a file not named in the last run line, is reviewed whole; do not re-raise what is already Open **or parked in `A1c_Backlog.md`** (search it for your file or step; do not read it whole).
- **Headings only when used:** create a part heading when it gets its first entry; delete it with its last entry. No empty skeletons. Exceptions: a code-review file heading (stub) stays once created, as the record of its review state (`reviewed YYYY-MM-DD`), and `D - Review limitations` is always filled after a review.
- **Heading levels:** under `### 3.2`: `#### 1 - General strategy` with `##### A - Logic`…, and `#### 2 - Stepwise strategy` with `##### S<n>` and `###### A - Approach`…. Under `### 3.3`: `#### Notebooks | Functions | Scripts`, then `##### <file> — S<n> · <state>`, then `###### A - Content`…. The step parts A–E of the plan review are lenses on A1a's A - Logic and B - Implementation, not A1a section letters.
- **IDs** are the part letter + number within its heading (`A1`, `C2`), never reused there. `Q` numbers are global and never reused.
- **References outside the file:** `Q2` (question), `P#G-B1` (plan review, general strategy, part B, entry 1), `P#S2-C1` (plan review, step 2, part C), `C#01_qc.qmd-A1` (code review, file, part A).
- **Other subsections:** you may read the whole inbox file but write only in yours. Do not repeat an issue already raised in another subsection (e.g. a plan problem found while reviewing code); cite its reference in your entry if it matters.
- **Dialogue:** André's lines start with `A:`, the AI's answers with `C:`.

## Entries (all subsections)

```
* C1 (YYYY-MM-DD): the problem in 2–3 sentences.
  - **Priority:** High | Moderate | Light      (optional on Q)
  - **Status:** Open
  - **Resolution:** what was changed (+ commit)
  - **Feedback:**
    A: …
    C: …
```

Q entries also carry the step and the request: `Q2 (YYYY-MM-DD) · S1 · from R3: …`.

- `Status` is `Open` or `Solved`. A Solved entry is removed; its full reference and resolution go into the A3 log entry of that session. An issue André decides not to act on is removed the same way, with the reason as its resolution.
- High and Moderate code issues are fixed before a step is considered finished.
- **Code-review stubs:** when a notebook, function file or script is built or changed, the building session adds `##### <file> — S<n> · not yet reviewed` to §3.3 under the right group. On first review the reviewer changes it to `reviewed YYYY-MM-DD`.
- **D - Review limitations** holds plain notes (no Priority, no Status), rewritten at each run — always fill it after a review.
- **Parking** (done by the AI at session end, see `A1c_Backlog.md`): entries idle for 7 days move to the backlog unless High, blocking on André, or citing an open request.
