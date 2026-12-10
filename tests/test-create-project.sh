#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

bash -n "$repo_root/scripts/create-project.sh"

for runtime in php go node; do
  target="$tmp/$runtime-sample"
  bash "$repo_root/scripts/create-project.sh" "$runtime" "$target"
  test -s "$target/README.md"
  test -s "$target/.env.example"
  test -s "$target/.gitignore"
  test -s "$target/.github/workflows/ci.yml"
  test -s "$target/.github/PULL_REQUEST_TEMPLATE.md"
  test -s "$target/.github/ISSUE_TEMPLATE/bug_report.yml"
  test -s "$target/.github/ISSUE_TEMPLATE/config.yml"
  test -s "$target/SECURITY.md"
  test -s "$target/.github/dependabot.yml"
  grep -Fq "D0kt0rFaust/github-workflows/.github/workflows/" "$target/.github/workflows/ci.yml"
  grep -Fq "@v1" "$target/.github/workflows/ci.yml"
  test ! -e "$target/Dockerfile"

  case "$runtime" in
    php)
      python3 -m json.tool "$target/composer.json" >/dev/null
      test -s "$target/phpunit.xml"
      grep -Fq 'package-ecosystem: composer' "$target/.github/dependabot.yml"
      (cd "$target" && composer validate --no-check-publish && composer install --no-interaction --prefer-dist --no-progress && composer test)
      ;;
    go)
      grep -Fq "module example.com/go-sample" "$target/go.mod"
      grep -Fq 'package-ecosystem: gomod' "$target/.github/dependabot.yml"
      test -z "$(gofmt -l "$target"/*.go)"
      (cd "$target" && go test ./... && go build ./...)
      ;;
    node)
      python3 -m json.tool "$target/package.json" >/dev/null
      python3 -m json.tool "$target/package-lock.json" >/dev/null
      grep -Fq 'package-ecosystem: npm' "$target/.github/dependabot.yml"
      (cd "$target" && npm ci --no-audit --no-fund && npm run lint && npm test && npm run build)
      ;;
  esac

  if bash "$repo_root/scripts/create-project.sh" "$runtime" "$target" >/dev/null 2>&1; then
    echo "Generator unexpectedly overwrote $target" >&2
    exit 1
  fi
done

docker_target="$tmp/node-docker"
bash "$repo_root/scripts/create-project.sh" node "$docker_target" --docker
test -s "$docker_target/Dockerfile"
test -s "$docker_target/.dockerignore"
grep -Fq "docker-build.yml@v1" "$docker_target/.github/workflows/ci.yml"
grep -Fq "push-image:" "$docker_target/.github/workflows/ci.yml"
grep -Fq 'package-ecosystem: docker' "$docker_target/.github/dependabot.yml"
docker build --tag starter-node-test "$docker_target"

if bash "$repo_root/scripts/create-project.sh" python "$tmp/invalid" >/dev/null 2>&1; then
  echo "Generator unexpectedly accepted an unsupported runtime" >&2
  exit 1
fi

echo "Project starter tests passed for PHP, Go, Node.js, Docker option, and overwrite protection."
