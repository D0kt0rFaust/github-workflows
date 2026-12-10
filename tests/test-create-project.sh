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
grep -Fq 'packages: write' "$docker_target/.github/workflows/ci.yml"
docker build --tag starter-node-test "$docker_target"

if bash "$repo_root/scripts/create-project.sh" python "$tmp/invalid" >/dev/null 2>&1; then
  echo "Generator unexpectedly accepted an unsupported runtime" >&2
  exit 1
fi

# Exercise GitHub repository creation with a fake gh executable; no remote API calls.
mock_bin="$tmp/mock-bin"
mkdir -p "$mock_bin"
cat > "$mock_bin/gh" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
if [[ "$1" == "auth" && "$2" == "status" ]]; then exit 0; fi
if [[ "$1" == "api" && "$2" == "user" ]]; then
  case "$4" in
    .login) printf '%s\n' 'D0kt0rFaust' ;;
    '.email // empty') printf '\n' ;;
    .id) printf '%s\n' '106579617' ;;
    *) exit 3 ;;
  esac
  exit 0
fi
if [[ "$1" == "repo" && "$2" == "create" ]]; then
  printf '%s\n' "$@" > "$GH_ARGS_LOG"
  exit 0
fi
echo "Unexpected gh invocation: $*" >&2
exit 4
MOCK
chmod +x "$mock_bin/gh"

github_target="$tmp/github-project"
GH_ARGS_LOG="$tmp/gh-args" PATH="$mock_bin:$PATH" \
  bash "$repo_root/scripts/create-project.sh" go "$github_target" --github D0kt0rFaust/test-starter
test -d "$github_target/.git"
test "$(git -C "$github_target" branch --show-current)" = "main"
git -C "$github_target" log -1 --format=%s | grep -Fxq "chore: initialize project from shared starter"
grep -Fxq 'D0kt0rFaust/test-starter' "$tmp/gh-args"
grep -Fxq -- '--private' "$tmp/gh-args"
grep -Fxq -- '--source' "$tmp/gh-args"
grep -Fxq "$github_target" "$tmp/gh-args"
grep -Fxq -- '--remote' "$tmp/gh-args"
grep -Fxq 'origin' "$tmp/gh-args"
grep -Fxq -- '--push' "$tmp/gh-args"

public_target="$tmp/public-project"
GH_ARGS_LOG="$tmp/gh-public-args" PATH="$mock_bin:$PATH" \
  bash "$repo_root/scripts/create-project.sh" node "$public_target" --github D0kt0rFaust/public-starter --public --docker
grep -Fxq -- '--public' "$tmp/gh-public-args"
! grep -Fxq -- '--private' "$tmp/gh-public-args"
test -s "$public_target/Dockerfile"




if bash "$repo_root/scripts/create-project.sh" go "$tmp/no-owner" --github invalid >/dev/null 2>&1; then
  echo "Generator unexpectedly accepted an invalid GitHub repository name" >&2
  exit 1
fi
if bash "$repo_root/scripts/create-project.sh" go "$tmp/public-without-repo" --public >/dev/null 2>&1; then
  echo "Generator unexpectedly accepted --public without --github" >&2
  exit 1
fi

echo "Project starter tests passed for PHP, Go, Node.js, Docker, overwrite protection, and mocked GitHub repository creation."
