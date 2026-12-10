#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Create a new project from the shared starter kit.
Usage: create-project.sh <php|go|node> <directory> [--docker] [--github OWNER/REPO] [--public]
Examples:
  create-project.sh go ../my-api
  create-project.sh node ../web-app --docker
  create-project.sh go ../my-api --github D0kt0rFaust/my-api
  create-project.sh node ../web-app --github D0kt0rFaust/web-app --docker --public

GitHub creation requires GitHub CLI (gh), Git, and an authenticated gh session.
Repositories are private by default; pass --public to create a public repository.
The target directory must not already exist. Existing projects are never overwritten.
USAGE
}

runtime="${1:-}"
target="${2:-}"
docker=false
github_repo=""
visibility="private"
if [[ "$runtime" == "-h" || "$runtime" == "--help" || -z "$runtime" ]]; then usage; exit 0; fi
if [[ "$runtime" != "php" && "$runtime" != "go" && "$runtime" != "node" ]]; then echo "Unsupported runtime: $runtime" >&2; usage >&2; exit 2; fi
if [[ -z "$target" || "$target" == -* ]]; then echo "A target directory is required." >&2; usage >&2; exit 2; fi

shift 2
while (($#)); do
  case "$1" in
    --docker) docker=true; shift ;;
    --github)
      if [[ $# -lt 2 || -z "$2" || "$2" == -* ]]; then
        echo "--github requires OWNER/REPO." >&2; exit 2
      fi
      github_repo="$2"
      shift 2
      ;;
    --public) visibility="public"; shift ;;
    --private) visibility="private"; shift ;;
    *)
      echo "Unknown option: $1" >&2; usage >&2; exit 2
      ;;
  esac
done

if [[ -n "$github_repo" && ! "$github_repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; then
  echo "Invalid GitHub repository name: $github_repo (expected OWNER/REPO)." >&2
  exit 2
fi
if [[ "$visibility" == "public" && -z "$github_repo" ]]; then
  echo "--public requires --github OWNER/REPO." >&2
  exit 2
fi
if [[ -n "$github_repo" ]]; then
  command -v git >/dev/null 2>&1 || { echo "Git is required for GitHub repository creation." >&2; exit 2; }
  command -v gh >/dev/null 2>&1 || { echo "GitHub CLI (gh) is required. Install it from https://cli.github.com/." >&2; exit 2; }
  gh auth status >/dev/null 2>&1 || { echo "GitHub CLI is not authenticated. Run: gh auth login" >&2; exit 2; }
fi
if [[ "$target" == "." || "$target" == ".." || "$target" == "/" ]]; then echo "Refusing unsafe target directory: $target" >&2; exit 2; fi
if [[ -e "$target" ]]; then echo "Refusing to overwrite existing path: $target" >&2; exit 1; fi

parent="$(dirname "$target")"
base="$(basename "$target")"
mkdir -p "$parent"
tmp="$(mktemp -d "$parent/.${base}.starter.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
slug="$(printf '%s' "$base" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9._-]+/-/g; s/^-+//; s/-+$//')"
if [[ -z "$slug" ]]; then echo "Could not derive a valid project name." >&2; exit 2; fi
mkdir -p "$tmp/.github/workflows" "$tmp/.github/ISSUE_TEMPLATE" "$tmp/src" "$tmp/tests"

cat > "$tmp/README.md" <<EOF
# $base

A $runtime project bootstrapped from [D0kt0rFaust/github-workflows](https://github.com/D0kt0rFaust/github-workflows).

## Requirements
- Git
$([[ "$runtime" == "php" ]] && echo "- PHP 8.3+ and Composer" || true)
$([[ "$runtime" == "go" ]] && echo "- Go 1.23+" || true)
$([[ "$runtime" == "node" ]] && echo "- Node.js 22+ and npm" || true)

## Local development
See the commands in the Makefile. Copy \`.env.example\` to \`.env\` and adjust values for your environment.

## CI
GitHub Actions runs the shared $runtime workflow on pull requests and pushes to \`main\`.
Review \`.github/workflows/ci.yml\` after creation; CI runs on pushes to \`main\` and pull requests.

## Deployment
Deployment is deliberately not enabled by default. Configure a GitHub Environment, add the required SSH secrets, and add a reviewed deployment caller when the target server and release procedure are known. See the [adoption guide](https://github.com/D0kt0rFaust/github-workflows/blob/v1/docs/ADOPTION.md).

## Security
Never commit \`.env\`, credentials, private keys, or production configuration.
EOF
cat > "$tmp/.env.example" <<'EOF'
APP_ENV=local
APP_PORT=8080
EOF
cat > "$tmp/.gitignore" <<'EOF'
.env
.env.*
!.env.example
.DS_Store
.idea/
.vscode/
coverage/
dist/
build/
vendor/
node_modules/
*.log
EOF
cat > "$tmp/.github/PULL_REQUEST_TEMPLATE.md" <<'EOF'
## Summary

## Changes
-

## Validation
- [ ] Tests pass
- [ ] Lint / formatting passes
- [ ] Documentation updated where needed

## Deployment impact
- [ ] No deployment impact
- [ ] Deployment steps documented
EOF
cat > "$tmp/.github/ISSUE_TEMPLATE/bug_report.yml" <<'EOF'
name: Bug report
description: Report a reproducible problem
title: "[Bug]: "
labels: ["bug"]
body:
  - type: textarea
    id: expected
    attributes:
      label: Expected behavior
    validations:
      required: true
  - type: textarea
    id: actual
    attributes:
      label: Actual behavior
    validations:
      required: true
  - type: textarea
    id: reproduce
    attributes:
      label: Steps to reproduce
    validations:
      required: true
EOF
cat > "$tmp/.github/ISSUE_TEMPLATE/feature_request.yml" <<'EOF'
name: Feature request
description: Propose an improvement
title: "[Feature]: "
labels: ["enhancement"]
body:
  - type: textarea
    id: problem
    attributes:
      label: Problem
    validations:
      required: true
  - type: textarea
    id: solution
    attributes:
      label: Proposed solution
    validations:
      required: true
EOF
cat > "$tmp/.github/ISSUE_TEMPLATE/config.yml" <<'EOF'
blank_issues_enabled: false
EOF

cat > "$tmp/SECURITY.md" <<'EOF'
# Security Policy

Do not report vulnerabilities in public issues. Use GitHub private vulnerability reporting when enabled.

- Never commit .env files, credentials, private keys, or production configuration.
- Store deployment credentials in GitHub Actions secrets or protected Environments.
- Do not expose production secrets to untrusted pull-request workflows.
- Review dependency updates and third-party Actions before merging.
- Protect main and require successful CI before merging.
EOF

cat > "$tmp/.github/dependabot.yml" <<'EOF'
version: 2
updates:
  - package-ecosystem: github-actions
    directory: /
    schedule:
      interval: weekly
EOF
case "$runtime" in
  php)
    cat >> "$tmp/.github/dependabot.yml" <<'EOF'
  - package-ecosystem: composer
    directory: /
    schedule:
      interval: weekly
EOF
    ;;
  go)
    cat >> "$tmp/.github/dependabot.yml" <<'EOF'
  - package-ecosystem: gomod
    directory: /
    schedule:
      interval: weekly
EOF
    ;;
  node)
    cat >> "$tmp/.github/dependabot.yml" <<'EOF'
  - package-ecosystem: npm
    directory: /
    schedule:
      interval: weekly
EOF
    ;;
esac

case "$runtime" in
php)
cat > "$tmp/composer.json" <<EOF
{
  "name": "app/$slug",
  "description": "$base",
  "type": "project",
  "require": { "php": "^8.3" },
  "require-dev": { "phpunit/phpunit": "^11.5" },
  "autoload": { "psr-4": { "App\\\\": "src/" } },
  "autoload-dev": { "psr-4": { "Tests\\\\": "tests/" } },
  "scripts": { "test": "phpunit" }
}
EOF
cat > "$tmp/src/Example.php" <<'EOF'
<?php
declare(strict_types=1);
namespace App;
final class Example {
    public static function message(): string { return 'Hello from PHP'; }
}
EOF
cat > "$tmp/tests/ExampleTest.php" <<'EOF'
<?php
declare(strict_types=1);
namespace Tests;
use App\Example;
use PHPUnit\Framework\TestCase;
final class ExampleTest extends TestCase {
    public function testMessage(): void { self::assertSame('Hello from PHP', Example::message()); }
}
EOF
cat > "$tmp/phpunit.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<phpunit bootstrap="vendor/autoload.php" colors="true">
  <testsuites>
    <testsuite name="default">
      <directory>tests</directory>
    </testsuite>
  </testsuites>
</phpunit>
EOF
cat > "$tmp/Makefile" <<'EOF'
.PHONY: install test lint
install:
	composer install
test:
	composer test
lint:
	find src tests -type f -name '*.php' -print0 | xargs -0 -r -n1 php -l
EOF
cat > "$tmp/.github/workflows/ci.yml" <<'EOF'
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
EOF
;;
go)
cat > "$tmp/go.mod" <<EOF
module example.com/$slug

go 1.23
EOF
cat > "$tmp/main.go" <<'EOF'
package main

import "fmt"

func main() { fmt.Println(message()) }
EOF
cat > "$tmp/message.go" <<'EOF'
package main

func message() string { return "Hello from Go" }
EOF
cat > "$tmp/main_test.go" <<'EOF'
package main

import "testing"

func TestMessage(t *testing.T) {
	if got := message(); got != "Hello from Go" {
		t.Fatalf("message() = %q", got)
	}
}
EOF
cat > "$tmp/Makefile" <<'EOF'
.PHONY: test lint build run
test:
	go test ./...
lint:
	test -z "$$(gofmt -l .)"
	go vet ./...
build:
	go build ./...
run:
	go run .
EOF
cat > "$tmp/.github/workflows/ci.yml" <<'EOF'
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
      go-version: '1.23'
EOF
;;
node)
cat > "$tmp/package.json" <<EOF
{
  "name": "$slug",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "scripts": {
    "lint": "node --check src/index.js",
    "test": "node --test",
    "build": "node --check src/index.js",
    "start": "node src/index.js"
  }
}
EOF
cat > "$tmp/package-lock.json" <<EOF
{
  "name": "$slug",
  "version": "0.1.0",
  "lockfileVersion": 3,
  "requires": true,
  "packages": { "": { "name": "$slug", "version": "0.1.0" } }
}
EOF
cat > "$tmp/src/index.js" <<'EOF'
import { createServer } from 'node:http';
import { fileURLToPath } from 'node:url';
export function message() { return 'Hello from Node.js'; }
if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const port = Number(process.env.APP_PORT || 8080);
  createServer((_request, response) => {
    response.writeHead(200, { 'content-type': 'text/plain; charset=utf-8' });
    response.end(message());
  }).listen(port, () => console.log('Listening on http://localhost:' + port));
}
EOF
cat > "$tmp/tests/index.test.js" <<'EOF'
import test from 'node:test';
import assert from 'node:assert/strict';
import { message } from '../src/index.js';
test('message returns the greeting', () => assert.equal(message(), 'Hello from Node.js'));
EOF
cat > "$tmp/Makefile" <<'EOF'
.PHONY: install test lint build start
install:
	npm ci
test:
	npm test
lint:
	npm run lint
build:
	npm run build
start:
	npm start
EOF
cat > "$tmp/.github/workflows/ci.yml" <<'EOF'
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
EOF
;;
esac

if [[ "$docker" == true ]]; then
sed -i '/^  contents: read$/a\  packages: write' "$tmp/.github/workflows/ci.yml"
cat >> "$tmp/.github/dependabot.yml" <<'EOF'
  - package-ecosystem: docker
    directory: /
    schedule:
      interval: weekly
EOF
cat > "$tmp/.dockerignore" <<'EOF'
.git
.github
.env
.env.*
!.env.example
node_modules
vendor
coverage
EOF
case "$runtime" in
php)
cat > "$tmp/Dockerfile" <<'EOF'
FROM php:8.3-cli
WORKDIR /app
COPY . .
CMD ["php", "-r", "require 'src/Example.php'; echo App\\Example::message(), PHP_EOL;"]
EOF
;;
go)
cat > "$tmp/Dockerfile" <<'EOF'
FROM golang:1.23-alpine AS build
WORKDIR /src
COPY go.mod ./
COPY *.go ./
RUN CGO_ENABLED=0 go build -o /app .
FROM alpine:3.21
COPY --from=build /app /app
ENTRYPOINT ["/app"]
EOF
;;
node)
cat > "$tmp/Dockerfile" <<'EOF'
FROM node:22-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev
COPY src ./src
ENV APP_PORT=8080
EXPOSE 8080
CMD ["npm", "start"]
EOF
;;
esac
cat >> "$tmp/.github/workflows/ci.yml" <<'EOF'

  docker:
    uses: D0kt0rFaust/github-workflows/.github/workflows/docker-build.yml@v1
    with:
      context: .
      file: ./Dockerfile
      image: ghcr.io/${{ github.repository }}
      tag: ${{ github.sha }}
      push-image: ${{ github.event_name == 'push' && github.ref == 'refs/heads/main' }}
EOF
fi

mv "$tmp" "$target"
trap - EXIT
echo "Created $runtime project at $target"

if [[ -n "$github_repo" ]]; then
  gh_user="$(gh api user --jq '.login')"
  gh_email="$(gh api user --jq '.email // empty')"
  if [[ -z "$gh_email" ]]; then
    gh_user_id="$(gh api user --jq '.id')"
    gh_email="${gh_user_id}+${gh_user}@users.noreply.github.com"
  fi

  git -C "$target" init --initial-branch=main
  git -C "$target" config user.name "$gh_user"
  git -C "$target" config user.email "$gh_email"
  git -C "$target" add --all
  git -C "$target" commit -m "chore: initialize project from shared starter"

  visibility_args=(--private)
  if [[ "$visibility" == "public" ]]; then visibility_args=(--public); fi

  gh repo create "$github_repo" "${visibility_args[@]}" \
    --source "$target" --remote origin --push \
    --description "$base" --confirm

  echo "Created GitHub repository: https://github.com/$github_repo"
  echo "Pushed main; GitHub Actions CI will start automatically."
else
  echo "Review README.md and .github/workflows/ci.yml before the first push."
  echo "To create and push a GitHub repository in one step, add: --github OWNER/REPO"
fi
echo "Deployment is not enabled; configure it separately when the target environment is known."
