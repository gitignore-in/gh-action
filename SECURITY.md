# Security Policy

## Reporting a Vulnerability

Please do not report security vulnerabilities through public GitHub issues.

Use GitHub's private vulnerability reporting instead:
[open a private security advisory](https://github.com/gitignore-in/gh-action/security/advisories/new).

Please include:

- A description of the vulnerability and its impact
- Steps to reproduce, or a minimal workflow YAML
- The action version you are using (`@main`, a tag, or a pinned SHA)
- Runner OS and architecture

Reports are handled on a best-effort basis by the maintainers. Details are kept
private until a fix is available.

## Scope

This policy covers the `gitignore-in/gh-action` repository, including `action.yml`,
the scripts in this repository, and the bundled binary update process described in
[docs/RELEASE.md](docs/RELEASE.md).

Vulnerabilities in the upstream `gitignore-in/gitignore-in` tool itself should be
reported to that repository.
