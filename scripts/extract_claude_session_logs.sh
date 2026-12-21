#!/usr/bin/env bash
# Run the Claude Code session-log extractor in Docker for this checkout.
#
# Used by the /extract-claude-session-logs command. Extra arguments are passed
# to extract_claude_session_log.py (e.g. --strict, --no-raw, --output DIR).
#
# Works on macOS/Linux and on Windows under Git Bash. On Windows, Docker cannot
# use the host's C:/... paths as container paths, and the extractor can't find
# the session folder from the container's working directory. So on Windows the
# script mounts the checkout at /work, finds the session folder in
# ~/.claude/projects itself, passes it with --project-dir, and rewrites dumped-
# image markers to host paths so they can be opened afterwards.
set -uo pipefail

r=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
if [ ! -f "$r/scripts/extract_claude_session_log.py" ]; then
  echo "no scripts/extract_claude_session_log.py under $r — not inside a checkout of this repo (or a candidate clone of it); nothing to extract" >&2
  exit 1
fi
if ! command -v docker >/dev/null 2>&1 || ! docker info >/dev/null 2>&1; then
  echo "docker is required to run the extractor and must be running — install Docker (or start Docker Desktop) and try again" >&2
  exit 1
fi

image="rfp-monster-session-log-extractor:local"
if ! docker build -q -t "$image" "$r/scripts" >/dev/null; then
  echo "docker build of the extractor image failed" >&2
  exit 1
fi

case "$(uname -s)" in
  MINGW* | MSYS* | CYGWIN*)
    win_root=$(cygpath -m "$r")
    win_projects=$(cygpath -m "$HOME/.claude/projects")
    win_tmp=$(cygpath -m "${TEMP:-$HOME/AppData/Local/Temp}")

    # Claude Code names the session folder after the Windows path with every
    # non-alphanumeric turned into '-'. The drive letter's case varies, so match
    # case-insensitively.
    want=$(printf '%s' "$win_root" | sed 's/[^A-Za-z0-9]/-/g')
    enc=$(ls "$HOME/.claude/projects" 2>/dev/null | grep -i -x -- "$want" | head -1)
    if [ -z "$enc" ]; then
      echo "no Claude session folder named $want (any case) in ~/.claude/projects — has Claude Code been run in this checkout?" >&2
      exit 1
    fi

    # A host --output DIR has to be mounted too; map it to /out.
    args=() out_mount=() out_host="$win_root"
    while [ $# -gt 0 ]; do
      if [ "$1" = "--output" ] && [ $# -ge 2 ] && [ "$2" != "-" ]; then
        mkdir -p "$2"
        out_host=$(cygpath -m "$(cd "$2" && pwd)")
        out_mount=(-v "$out_host:/out")
        args+=(--output /out)
        shift 2
      else
        args+=("$1")
        shift
      fi
    done
    case " ${args[*]-} " in *" --output "*) ;; *) args+=(--output /work) ;; esac

    log=$(mktemp)
    MSYS_NO_PATHCONV=1 docker run --rm -e HOME=/home/u -w /work \
      -v "$win_root:/work" \
      -v "$win_projects:/home/u/.claude/projects:ro" \
      -v "$win_tmp:/tmp" \
      "${out_mount[@]}" \
      "$image" /extractor/extract_claude_session_log.py \
      --project-dir "/home/u/.claude/projects/$enc" "${args[@]}" 2>&1 \
      | sed -e "s#/work/#$win_root/#g" -e "s#/out/#$out_host/#g" | tee "$log"
    status=${PIPESTATUS[0]}

    # Image markers name container paths (/tmp/...); point them at the host
    # temp folder so the description pass can open them.
    grep -o 'wrote .*\.md$' "$log" | sed 's/^wrote //' | while IFS= read -r md; do
      [ -f "$md" ] && sed -i "s#Image dumped to \`/tmp/#Image dumped to \`$win_tmp/#g" "$md"
    done
    rm -f "$log"
    exit "$status"
    ;;
  *)
    mounts=(-v "$r:$r" -v /tmp:/tmp)
    [ -d "$HOME/.claude/projects" ] && mounts+=(-v "$HOME/.claude/projects:$HOME/.claude/projects:ro")
    exec docker run --rm -e HOME="$HOME" -u "$(id -u):$(id -g)" -w "$r" "${mounts[@]}" "$image" \
      /extractor/extract_claude_session_log.py --output "$r" "$@"
    ;;
esac
