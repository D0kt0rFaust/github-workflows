# Security Policy

## Reporting a vulnerability

Do not report security vulnerabilities in public issues. Contact the repository owner privately through GitHub's security reporting feature when it is enabled, or use GitHub's private vulnerability reporting.

## Project defaults

- Never commit `.env`, credentials, private keys, access tokens, or production configuration.
- Store deployment credentials in GitHub Actions secrets or protected Environments.
- Do not expose production secrets to pull-request workflows from untrusted forks.
- Review dependency updates and third-party Actions before merging.
- Enable branch protection and require successful CI before merging to `main`.
