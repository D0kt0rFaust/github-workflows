# Shared GitHub Actions

Reusable CI/CD workflows for repositories owned by the connected GitHub accounts.

## Principles
- Reusable workflows use `workflow_call`; consumer repositories keep small caller workflows.
- Pull requests run validation only. Deployment is opt-in and separate.
- Secrets stay in the consuming repository or its GitHub Environment.
- Workflows use least-privilege permissions and pinned major action versions.
- No repository is enrolled automatically. `nngbb/kultinvest` is explicitly out of scope.

## Workflow catalog
- `php-ci.yml`: Composer validation, PHP syntax checks, optional PHPUnit.
- `go-ci.yml`: gofmt, go vet, tests, build.
- `node-ci.yml`: npm ci, optional lint/test/build.
- `docker-build.yml`: build and optionally publish an image.
- `ssh-deploy.yml`: opt-in SSH deployment.
- `smoke-test.yml`: HTTP smoke test.

See [docs/ADOPTION.md](docs/ADOPTION.md) and ready-to-copy [consumer examples](examples/). To add CI to an existing repository, use `scripts/init-repo.sh`. To generate a complete new project, clone this repository and run `bash scripts/create-project.sh go ../my-api` (or `php` / `node`; add `--docker` for a Dockerfile and Docker workflow). See [the project starter guide](docs/PROJECT-TEMPLATE.md). The integration suite in `.github/workflows/integration-test.yml` exercises PHP, Go, Node.js, and Docker workflows against minimal fixtures.

## Versioning
Consumers should pin this workflow repository to a reviewed release tag (for example `@v1`). Breaking changes require a new major version. To create an immutable major tag and GitHub release, run **Actions → Create version release** on `main` and keep the default `v1` input. The workflow refuses to overwrite an existing tag.

## Security
Never commit credentials, private keys, tokens, production hosts, or environment files here. Configure secrets in each consumer repository or environment.
