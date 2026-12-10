# Adoption guide

This repository is a library of reusable workflows. It does not deploy anything until a consumer adds a caller workflow.

## 1. Pin a version
Reference workflows with `D0kt0rFaust/github-workflows/.github/workflows/<name>@v1`. The `v1` compatibility branch currently points to the first merged baseline. For stronger supply-chain integrity, pin the reusable workflow to the reviewed full commit SHA instead. Breaking changes will use a new major branch.

## One-command bootstrap

From the root of a consumer repository, download and run the bootstrap script:

```bash
curl -fsSLo /tmp/init-repo.sh https://raw.githubusercontent.com/D0kt0rFaust/github-workflows/v1/scripts/init-repo.sh
bash /tmp/init-repo.sh php # or go, node, docker
```

It creates `.github/workflows/ci.yml` and refuses to overwrite an existing file. Review the generated workflow before committing it. The script does not configure deployment secrets or enable production deployment.

## Ready-to-copy examples

Copy the appropriate file from [examples/](../examples/) into the consumer repository at `.github/workflows/`. The examples use the `v1` compatibility branch. For stronger supply-chain integrity, replace `@v1` with the reviewed full commit SHA.

Available examples: PHP CI, Go CI, Node.js CI, Docker build/publish, and SSH deployment.

## 2. PHP
Create `.github/workflows/ci.yml`:

```yaml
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
```

## 3. Go
```yaml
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
```

## 4. Node.js
```yaml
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
```

## 5. Docker
Call `docker-build.yml` from a consumer workflow. Set `push-image: true` only on trusted branches and provide registry credentials as secrets. The reusable workflow supports GHCR login using the caller's `GITHUB_TOKEN`. The image repository name is normalized to lowercase to comply with OCI/Docker image naming rules.

## 6. SSH deployment
Deployment is deliberately separate from CI. Configure repository or Environment secrets:
- `DEPLOY_HOST`: DNS name or IP of the target server.
- `DEPLOY_USER`: SSH account.
- `DEPLOY_SSH_KEY`: private key (never commit it).
- `DEPLOY_KNOWN_HOSTS`: verified known_hosts entry (never disable host verification).

The reusable workflow maps these repository secrets to `deploy_host`, `deploy_user`, `deploy_ssh_key`, and `deploy_known_hosts` inputs. Keep underscores in the `secrets:` mapping; GitHub secret identifiers cannot contain hyphens.

Call the workflow only from a protected branch/environment. The deploy workflow transfers a prepared artifact to a remote directory and runs a caller-supplied command. Review the command and target before enabling it. This generic workflow does not guess application paths, service names, migration commands, or rollback procedures.

## 7. Smoke test
Use `smoke-test.yml` after deployment with the public URL and expected HTTP status. Add application-specific checks in the consumer repository.

## 8. Required safeguards
- Protect `main`; require PR review and successful CI.
- Use GitHub Environments for production and required reviewers where available.
- Grant only required token permissions.
- Pin third-party actions to full commit SHAs in production-grade consumers.
- Do not pass production secrets to untrusted pull-request workflows.
- Set concurrency groups for deployment jobs.
