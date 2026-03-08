# Pre-Commit Hook: Lint & Format

Automatically lint and format code before every commit to maintain consistent code quality.

## Claude Code Hook Configuration

Add to your `.claude/settings.json`:

```json
{
  "hooks": {
    "PreCommit": [
      {
        "command": "if [ -f pyproject.toml ]; then ruff check --fix . && ruff format .; elif [ -f package.json ]; then npx eslint --fix . && npx prettier --write .; elif [ -f go.mod ]; then gofmt -w . && golangci-lint run ./...; elif [ -f Cargo.toml ]; then cargo fmt && cargo clippy -- -D warnings; fi",
        "blocking": true
      }
    ]
  }
}
```

## Pre-Commit Framework Configuration

Install: `pip install pre-commit`

### `.pre-commit-config.yaml` — Python

```yaml
repos:
  - repo: https://github.com/astral-sh/ruff-pre-commit
    rev: v0.8.0
    hooks:
      - id: ruff
        args: [--fix]
      - id: ruff-format

  - repo: https://github.com/pre-commit/mirrors-mypy
    rev: v1.13.0
    hooks:
      - id: mypy
        additional_dependencies: []
```

### `.pre-commit-config.yaml` — JavaScript / TypeScript

```yaml
repos:
  - repo: https://github.com/pre-commit/mirrors-eslint
    rev: v9.15.0
    hooks:
      - id: eslint
        files: \.[jt]sx?$
        args: [--fix]
        additional_dependencies:
          - eslint@9
          - typescript-eslint@8

  - repo: https://github.com/pre-commit/mirrors-prettier
    rev: v4.0.0-alpha.8
    hooks:
      - id: prettier
        files: \.(js|jsx|ts|tsx|json|css|md)$
```

### `.pre-commit-config.yaml` — Go

```yaml
repos:
  - repo: https://github.com/dnephin/pre-commit-golang
    rev: v0.5.1
    hooks:
      - id: go-fmt
      - id: go-vet
      - id: go-imports

  - repo: https://github.com/golangci/golangci-lint
    rev: v1.62.0
    hooks:
      - id: golangci-lint
```

### `.pre-commit-config.yaml` — Rust

```yaml
repos:
  - repo: https://github.com/doublify/pre-commit-rust
    rev: v1.0
    hooks:
      - id: fmt
      - id: cargo-check
      - id: clippy
        args: [--all-targets, --, -D, warnings]
```

### `.pre-commit-config.yaml` — Multi-Language

```yaml
repos:
  # General
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v5.0.0
    hooks:
      - id: trailing-whitespace
      - id: end-of-file-fixer
      - id: check-yaml
      - id: check-json
      - id: check-toml
      - id: check-merge-conflict
      - id: check-added-large-files
        args: [--maxkb=500]
      - id: detect-private-key

  # Python
  - repo: https://github.com/astral-sh/ruff-pre-commit
    rev: v0.8.0
    hooks:
      - id: ruff
        args: [--fix]
      - id: ruff-format

  # JavaScript/TypeScript
  - repo: https://github.com/pre-commit/mirrors-prettier
    rev: v4.0.0-alpha.8
    hooks:
      - id: prettier
        files: \.(js|jsx|ts|tsx|json|css|md)$
```

## Setup

```bash
# Install pre-commit
pip install pre-commit

# Install hooks in the repo
pre-commit install

# Run on all files (first time)
pre-commit run --all-files

# Update hook versions
pre-commit autoupdate
```

## Troubleshooting

- **Hook fails on CI but passes locally**: Ensure the same versions are pinned in `.pre-commit-config.yaml`
- **Hook is too slow**: Use `pre-commit run --files <changed-files>` or configure `stages: [pre-commit]`
- **Need to skip temporarily**: `git commit --no-verify` (use sparingly)
