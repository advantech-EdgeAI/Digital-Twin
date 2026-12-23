#!/usr/bin/env bash
set -euo pipefail

PARENT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PARENT_NAME="$(basename "$PARENT_DIR")"

SUBMODULES=(
  examples/AMR-Compact
  examples/Agent-SO101-ARM
  examples/EtherCAT-ARM
  examples/MMR-Concept
)

echo "=== Update all submodule references in $PARENT_NAME ==="
echo ""

CHANGES=()

for sub in "${SUBMODULES[@]}"; do
  full_path="$PARENT_DIR/$sub"

  gitdir="%(cd "$full_path" && git rev-parse --git-dir 2>/dev/null)" || true
  if [[ -z "$gitdir" ]]; then
    echo "SKIPPED $sub — not initialized"
    continue
  fi

  current="$(git -C "$full_path" rev-parse HEAD)"

  if ! git -C "$full_path" fetch origin 2>/dev/null; then
    echo "X $sub — fetch failed, skipping"
    continue
  fi

  latest="$(git -C "$full_path" rev-parse origin/main)"

  if [[ "$current" == "$latest" ]]; then
    echo "= $sub — up to date @ ${current:0:7}"
    continue
  fi

  git -C "$full_path" checkout main 2>/dev/null || true
  git -C "$full_path" reset --hard origin/main >/dev/null
  new="$(git -C "$full_path" rev-parse HEAD)"

  echo "+ $sub  $current -> $new (heads/main) OK"
  CHANGES+=("$sub")
done

if [[ ${#CHANGES[@]} -eq 0 ]]; then
  echo ""
  echo "All submodules already up to date."
  exit 0
fi

echo ""
echo "=== Committing to $PARENT_NAME ==="
pushd "$PARENT_DIR" >/dev/null
git add -- "${CHANGES[@]}"
NEW_COMMIT="$(git rev-parse HEAD)"
popd >/dev/null

echo "Parent ($PARENT_NAME): $NEW_COMMIT"
echo "Run: git -C "$PARENT_DIR" commit -m 'update submodules'"
