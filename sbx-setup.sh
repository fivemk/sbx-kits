#!/usr/bin/env bash
set -euo pipefail

if ! command -v sbx >/dev/null 2>&1; then
  echo "Missing required command: sbx." >&2
  exit 1
fi

sbx login
sbx policy init balanced
sbx settings set platform.images.useDHI true
sbx settings set kit.allowedSources "[\"docker.io/\",\"dhi.io/\",\"github.com/\",\"ghcr.io/\"]"
sbx settings set model.server.enabled false
sbx settings set telemetry.disabled true
sbx settings set diagnostics.autoUpload no
sbx setup ssh
sbx daemon restart
