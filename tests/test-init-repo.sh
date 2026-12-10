#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

for runtime in php go node docker; do
  workdir="$tmp/$runtime"
  mkdir -p "$workdir"
  (
    cd "$workdir"
    bash "$repo_root/scripts/init-repo.sh" "$runtime"
    test -s .github/workflows/ci.yml
    grep -Fq 'D0kt0rFaust/github-workflows/.github/workflows/' .github/workflows/ci.yml
    grep -Fq '@v1' .github/workflows/ci.yml
    printf 'sentinel\n' > .github/workflows/ci.yml
    if bash "$repo_root/scripts/init-repo.sh" "$runtime" >/dev/null 2>&1; then
      echo "Bootstrap unexpectedly overwrote an existing workflow for $runtime" >&2
      exit 1
    fi
    grep -Fxq 'sentinel' .github/workflows/ci.yml
  )
done

echo "Bootstrap tests passed for php, go, node, and docker."
