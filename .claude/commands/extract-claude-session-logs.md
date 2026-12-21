---
description: Extract all Claude Code session logs for this project
allowed-tools: Bash(bash scripts/extract_claude_session_logs.sh:*), Bash(grep:*), Read, Edit
---

Run the session log extractor and report what it wrote. It runs in Docker (see [scripts/Dockerfile](../../scripts/Dockerfile)) so no local Python install is required — only Docker itself.

**Run it.** From the root of this checkout, run this with the Bash tool (it is a bash script, so on Windows it needs Git Bash, not PowerShell or cmd):

```bash
bash scripts/extract_claude_session_logs.sh $ARGUMENTS
```

[scripts/extract_claude_session_logs.sh](../../scripts/extract_claude_session_logs.sh) works on macOS, Linux and Windows (Git Bash). On Windows it mounts the checkout at `/work`, finds this checkout's session folder in `~/.claude/projects` itself, and rewrites image markers to host paths, because Docker can't use `C:/...` paths inside the container.

**Scoping.** Run from inside this repo's checkout, a candidate clone of it, or a subdirectory of either, the extractor resolves your session from your working directory alone — no clone-naming convention required. If `scripts/extract_claude_session_logs.sh` isn't there, or the script says it is not inside a checkout of this repo, stop and say so. Also stop and report the message if it says Docker is missing or not running, or that no session folder matched; do not re-run without the scoping.

The container only gets read-only access to `~/.claude/projects` (not your whole home directory), plus read-write access to this checkout and the temp folder (where pasted images get dumped) — nothing else on your machine is exposed to it.

Defaults to `--all`, writing **two files per session** into the repo root:

| File | What it is |
|---|---|
| `session_log_<session-id>.md` | The readable turn-by-turn log. Condensed: tool calls become one bullet each, results become a short note, images become a text description. |
| `claude_session_log_raw_<session-id>.json` | The raw envelope. Full conversation, full tool inputs, tool results capped at 4 KB with their original size recorded, and every pasted image inlined as base64. |

Note the naming: only the raw file is prefixed `claude_`. The markdown keeps its unprefixed `session_log_` name because the downstream consumer that selects it matches only the `codex_` and `copilot_` prefixes — renaming it would make it invisible.

Pass-through args (optional): `--output DIR` for a different directory, `--strict` to only export sessions started in this exact directory (no parent-dir walk, no newest-anywhere fallback), or a single session id / `--output -` to override and extract just one. `--no-raw` skips the envelope; `--raw-tool-result-bytes N` changes the tool-result cap (negative for no cap). For Codex transcripts use `scripts/extract_codex_session_log.py` instead, and for Copilot `scripts/extract_copilot_session_log.py`.

**Then describe any dumped images.** The extractor can't see images, so it dumps each pasted image to a temp file and leaves a marker in the log:
`[Image dumped to `<path>` — description pending]`. For every such marker in the files just written, `Read` the image at `<path>`, then `Edit` every occurrence of that marker (the same image can appear more than once) to `[Image: <one- or two-sentence description>. Text: <any text visible in the image, or "none">]`. Skip this pass if no markers are present. If an image can't be read, don't report the job as done: say which logs still have pending markers.

This pass applies to the **markdown only**. The raw envelope already carries the real image bytes, so it needs no description pass — and it must not be hand-edited.

**Finally, tell the user to upload both files.** Give the full paths, then tell them to drag *both* the `session_log_<session-id>.md` and the `claude_session_log_raw_<session-id>.json` into Qualified. The markdown is what gets scored; the raw envelope is what lets a human grader see the images and the agent's actual output. Uploading only one of them loses half the picture.
