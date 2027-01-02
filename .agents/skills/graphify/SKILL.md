---
name: graphify
description: Query the indexed Sakinah repository graph via Graphify MCP to explore architecture, find symbols, trace callers/dependencies, assess change impact, locate linked tests, and recall saved repository memory.
---

# Graphify — Codebase Intelligence Skill

Use this skill when exploring, debugging, refactoring, or answering architecture questions about **`YasineBoujnah/quran-halalmusic-play-app`** using the connected **`graphify_graphify`** MCP server.

## Repository Binding

- **Workspace:** `yassine-s-workspace-94d2ad`
- **Repository:** `YasineBoujnah/quran-halalmusic-play-app`
- **Repository ID:** `53c9bd1d-fca8-41a9-93c8-bf33796486c7`
- **Indexed Branch:** `main` (local development happens on `dev`; always double-check local files before editing)

## Workflow

1. **Confirm scope when unsure:** Call `list_repositories` (or `setup_status`) to confirm the repository is `ready` and get its current `repositoryId`. Never invent IDs.
2. **Choose the right read tool:**
   - Architecture / broad question → `query_graph` or `graphify_rank_files`
   - Locate a symbol (class/method/widget) → `graphify_find`
   - Inspect a specific symbol → `graphify_node`
   - Who calls this symbol? → `graphify_callers`
   - How does A reach B? → `graphify_trace`
   - File neighbors & imports/exports → `graphify_file_neighbors` / `graphify_imports_exports`
   - Change impact before editing → `graphify_impact`
   - Linked test files → `graphify_tests_for`
   - Saved decisions & context → `recall`
3. **Verify before acting:**
   - Always check `resolved` on `graphify_node` results. If `resolved: semantic`, treat it as a suggestion and verify the real symbol in local code before editing.
   - An empty caller list only means no indexed callers were found—confirm locally before deleting code.
   - Because the hosted index tracks `main` while active work is on `dev`, read local files in `E:\Projects\quran-app` before making edits.
4. **Never leak secrets:** Do not pass credentials, keystores, tokens, `.env` values, or `google-services.json` contents in any Graphify tool call.
