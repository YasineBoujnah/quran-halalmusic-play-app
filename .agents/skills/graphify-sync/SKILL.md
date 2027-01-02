---
name: graphify-sync
description: Keep the Graphify MCP repository index and durable memory synchronized with YasineBoujnah/quran-halalmusic-play-app after code changes, branch merges, or architectural decisions.
---

# Graphify Sync — Index & Memory Synchronization Skill

Use this skill after major feature merges, architectural changes, or when the user asks to refresh Graphify's view of **`YasineBoujnah/quran-halalmusic-play-app`**.

## Repository Binding

- **Workspace:** `yassine-s-workspace-94d2ad` (Free plan)
- **Repository:** `YasineBoujnah/quran-halalmusic-play-app`
- **Repository ID:** `53c9bd1d-fca8-41a9-93c8-bf33796486c7`
- **Default Indexed Branch:** `main` (Note: on the Free plan, only the default branch `main` is indexed, and only `README.md` is indexed from documents)

## Sync Checklist

1. **Check current status:**
   - Call `setup_status` and `list_repositories` on `graphify_graphify`.
   - Confirm `state: "ready"`, check `nodeCount`, and verify whether indexing is already running.
2. **Trigger re-index (when needed):**
   - If the index is stale after a merge to `main`, or if the last index failed, call `index_repository` with `repository: "YasineBoujnah/quran-halalmusic-play-app"`.
   - Do **not** poll in a tight loop—check `setup_status` or `list_repositories` every 1–2 minutes.
   - If working on `dev`, remind the user that Free-plan indexing tracks `main` until `dev` is merged.
3. **Sync durable memory (only when requested or after key decisions):**
   - Use `remember` strictly for high-signal, non-sensitive decisions (architecture boundaries, branch policy, API endpoints, known platform quirks).
   - Check the tool response to confirm whether the memory was saved or queued for review.
   - **Never** store passwords, API keys, service account JSON, keystore base64, or signing secrets in Graphify memory.
4. **Verify freshness:**
   - Run a quick `query_graph` or `graph_stats` check after indexing completes to confirm updated coverage.
   - Note any discrepancy between the indexed snapshot (`main`) and the local checked-out branch (`dev`).
