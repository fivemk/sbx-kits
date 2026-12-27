#!/usr/bin/env bash
set -euo pipefail

if [ -z "${SBX_SANDBOX_NAME:-}" ]; then
  echo "Missing sandbox name context." >&2
  exit 1
fi

sbx exec "$SBX_SANDBOX_NAME" -- sh -lc '
  cd /home/agent
  cp AGENTS.md sbx_guidance_context.md
  context="- **Docker Sandboxes Guidance** (\`sbx\`) — See only when needed \`/home/agent/sbx_guidance_context.md\`."
  printf "%s\n" "$context" > AGENTS.md
  printf "%s\n" "$context" > .codex/AGENTS.md
  printf "%s\n" "$context" > .claude/CLAUDE.md
  printf "%s\n" "$context" > .gemini/GEMINI.md
'
