#!/usr/bin/env bash
set -euo pipefail

for file in .sbxenv.yaml sbx-setup.sh sbx-context.sh; do
  curl -fsSL "https://raw.githubusercontent.com/fivemk/sbx-kits/main/$file" \
    -o "$HOME/$file"

  if [[ "$file" == *.sh ]]; then
    chmod +x "$HOME/$file"
  fi
done

echo "Done. Downloaded '.sbxenv.yaml', 'sbx-setup.sh', 'sbx-context.sh in' your home directory."
