# Logs - DiseaseCurves

> One entry per session, append-only. Template in `A0_Context.md`.

## 2026-12-13 - Set up `llm/`
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** implement the structure described in `llm/Logic.md`.
- **Changes:** created `A0_Context.md`, `A1_Plan/` (plan, inbox, backlog), `A3_Logs.md`, `A4_Guides/` (A4a, A4b, A4d), `Z_Notes/`, `CLAUDE.md`, `AGENTS.md`; `Logic.md` `.llm/` → `llm/` and new §12. No code changed. André chose: OMM12-style code rules with migration later, steps `draft`, pointer files only, personal local project. Decisions `D1`-`D9` proposed; `Q1`-`Q10` opened.
- **Commit:** the commit that adds this entry
- **Next:** answer `Q1`-`Q5`, then review the plan.

## 2026-12-13 - Ignore data files
- **Type:** code
- **LLM:** Claude Sonnet 5.5
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** keep data files out of git.
- **Changes:** `.gitignore` now excludes `data/` except `DataSummary.md`; A4a updated. `Q9` data part solved; `Q9` reduced to whether `llm/` is committed.
- **Commit:** the commit that adds this entry
- **Next:** answer `Q1`-`Q5`.

## 2026-12-13 - Migration plan and its decisions
- **Type:** code
- **LLM:** Claude Sonnet 5.5 (plan written by an Opus agent)
- **Link:** https://claude.ai/code/session_013ZY5zVdm7eUM78a7o3LjjP
- **Request:** plan the migration to the A4a layout (`Q7`) and settle its open decisions.
- **Changes:** `Z_Notes/2026-12-13_migration_plan.md` created; decisions D1-D7 recorded in its §7; note added to `Q8`; `Q4` corrected; `Q11` opened. No code changed.
- **Commit:** the commit that adds this entry
- **Next:** start the plan at step 0, when André asks.
