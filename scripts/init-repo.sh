#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: init-repo.sh <php|go|node|docker>

Run from the root of the consumer repository. Creates
.github/workflows/ci.yml using the shared v1 reusable workflow.
Existing files are never overwritten.
USAGE
}

runtime="${1:-}"
case "$runtime" in
  php|go|node|docker) ;;
  -h|--help|"") usage; exit 0 ;;
  *) echo "Unsupported runtime: $runtime" >&2; usage >&2; exit 2 ;;
esac

target=".github/workflows/ci.yml"
if [[ -e "$target" ]]; then
  echo "Refusing to overwrite $target" >&2
  exit 1
fi

mkdir -p .github/workflows

case "$runtime" in
  php)
    cat > "$target" <<'YAML'
name: CI
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
jobs:
  php:
    uses: D0kt0rFaust/github-workflows/.github/workflows/php-ci.yml@v1
    with:
      php-version: '8.3'
      run-tests: true
YAML
    ;;
  go)
    cat > "$target" <<'YAML'
name: CI
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
jobs:
  go:
    uses: D0kt0rFaust/github-workflows/.github/workflows/go-ci.yml@v1
    with:
      go-version: stable
YAML
    ;;
  node)
    cat > "$target" <<'YAML'
name: CI
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
jobs:
  node:
    uses: D0kt0rFaust/github-workflows/.github/workflows/node-ci.yml@v1
    with:
      node-version: '22'
      package-manager: npm
      run-build: true
YAML
    ;;
  docker)
    cat > "$target" <<'YAML'
name: Docker
on:
  pull_request:
    branches: [main]
  push:
    branches: [main]
permissions:
  contents: read
  packages: write
jobs:
  build:
    uses: D0kt0rFaust/github-workflows/.github/workflows/docker-build.yml@v1
    with:
      image: ghcr.io/${{ github.repository }}
      tag: ${{ github.sha }}
      push-image: ${{ github.event_name == 'push' }}
YAML
    ;;
esac

echo "Created $target for $runtime."
echo "Review the workflow, commit it, and check that the repository's default branch is main."
