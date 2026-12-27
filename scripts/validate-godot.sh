#!/usr/bin/env bash

set -euo pipefail

projects=(
  "godot/tankgame"
  "godot/debtcrush"
)

for project in "${projects[@]}"; do
  log_file="$(mktemp)"
  echo "Validating $project..."
  if ! godot --headless --path "$project" --editor --quit >"$log_file" 2>&1; then
    cat "$log_file"
    rm -f "$log_file"
    exit 1
  fi

  cat "$log_file"
  if grep -Eq "SCRIPT ERROR|Parse Error|Failed to load script" "$log_file"; then
    rm -f "$log_file"
    exit 1
  fi
  rm -f "$log_file"
done
