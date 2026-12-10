# Project starter kit

Clone this repository and use `scripts/create-project.sh` to generate a complete starter repository locally or create and push a GitHub repository in the same command. It creates a clean project directory with a runtime-specific example, tests, Makefile, environment example, GitHub issue and pull-request templates, Dependabot configuration, security guidance, and a caller for the shared CI workflow.

```bash
git clone https://github.com/D0kt0rFaust/github-workflows.git
cd github-workflows
```

## Supported starters

| Command | Generated project | CI |
|---|---|---|
| `php` | Composer, PSR-4 example class, PHPUnit test | Shared PHP CI |
| `go` | Go module, example program, unit test | Shared Go CI |
| `node` | Node.js ESM app, built-in test, npm lockfile | Shared Node.js CI |

Add `--docker` to generate a runtime-specific Dockerfile and add the shared Docker build workflow. Docker images are built on pull requests and pushed to GHCR only after a push to `main`.

## Create a project

Clone this repository, install [GitHub CLI](https://cli.github.com/), and authenticate once with `gh auth login`.

Create a private Go repository and push its initial commit:

```bash
bash scripts/create-project.sh go ../my-api --github D0kt0rFaust/my-api
```

Create a public Node.js repository with Docker:

```bash
bash scripts/create-project.sh node ../web-app --github D0kt0rFaust/web-app --docker --public
```

The `--github OWNER/REPO` option initializes Git on `main`, creates an initial commit, creates the remote repository, adds `origin`, and pushes the branch. Private visibility is the default; use `--public` only when a public repository is intended. GitHub Actions starts CI after the first push.

If you only want a local scaffold, omit `--github`; no GitHub CLI authentication is then required.

The target directory must not already exist. The generator builds the project in a temporary directory and moves it into place only after generation succeeds. It does not overwrite existing files.

## First run

1. Review the generated README and source code.
2. Copy `.env.example` to `.env` and set local values.
3. Run the runtime-specific commands in `Makefile`.
4. If you did not use `--github`, initialize Git and push to a GitHub repository with `main` as its default branch.
5. Check the first Actions run and adjust runtime versions or scripts if needed.

## Deployment

Deployment is not enabled by the generator. This is intentional: a safe deployment needs a known host, account, destination directory, service restart procedure, health check, and rollback plan. Follow [ADOPTION.md](ADOPTION.md) and add a reviewed deployment workflow only after those details are configured.

## Scope

The generator can create a GitHub repository and push the initial commit when `--github OWNER/REPO` is supplied. It does not configure branch protection, add secrets, provision servers, or deploy applications.
