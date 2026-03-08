# Pre-Commit Hook: Security Scanning

Automatically scan for secrets, vulnerabilities, and security issues before every commit.

## Claude Code Hook Configuration

Add to your `.claude/settings.json`:

```json
{
  "hooks": {
    "PreCommit": [
      {
        "command": "gitleaks protect --staged --no-banner",
        "blocking": true
      }
    ]
  }
}
```

## Secret Detection

### Gitleaks

Fast, lightweight secret scanner.

**Install**:
```bash
# macOS
brew install gitleaks
# Go
go install github.com/gitleaks/gitleaks/v8@latest
```

**Pre-commit config**:
```yaml
repos:
  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.21.2
    hooks:
      - id: gitleaks
```

**Custom rules** (`.gitleaks.toml`):
```toml
[allowlist]
paths = [
  '''test/.*''',
  '''.*_test\.go''',
]

[[rules]]
id = "custom-api-key"
description = "Custom API Key Pattern"
regex = '''MYAPP_API_KEY\s*=\s*["']?[A-Za-z0-9]{32,}["']?'''
secretGroup = 0
```

### detect-secrets (Yelp)

Supports baseline files to track known secrets.

**Install**: `pip install detect-secrets`

**Pre-commit config**:
```yaml
repos:
  - repo: https://github.com/Yelp/detect-secrets
    rev: v1.5.0
    hooks:
      - id: detect-secrets
        args: [--baseline, .secrets.baseline]
```

**Setup**:
```bash
# Create baseline (marks existing findings as known)
detect-secrets scan > .secrets.baseline

# Audit baseline
detect-secrets audit .secrets.baseline
```

### TruffleHog

Deep scanning including git history.

**Install**:
```bash
# macOS
brew install trufflehog
# Docker
docker pull trufflesecurity/trufflehog
```

**Pre-commit config**:
```yaml
repos:
  - repo: https://github.com/trufflesecurity/trufflehog
    rev: v3.84.1
    hooks:
      - id: trufflehog
        args: [--only-verified]
```

## Dependency Vulnerability Scanning

### Pre-commit hooks for dependency auditing:

```yaml
repos:
  # Python
  - repo: local
    hooks:
      - id: pip-audit
        name: pip-audit
        entry: pip-audit
        language: python
        files: (requirements.*\.txt|pyproject\.toml)$
        pass_filenames: false
        additional_dependencies: [pip-audit]

  # Node.js
  - repo: local
    hooks:
      - id: npm-audit
        name: npm-audit
        entry: npm audit --audit-level=high
        language: system
        files: package-lock\.json$
        pass_filenames: false
```

## SAST (Static Application Security Testing)

### Semgrep

Language-agnostic SAST with community rules.

**Install**: `pip install semgrep`

**Pre-commit config**:
```yaml
repos:
  - repo: https://github.com/semgrep/semgrep
    rev: v1.96.0
    hooks:
      - id: semgrep
        args: [--config, auto, --error]
```

**Claude Code hook**:
```json
{
  "hooks": {
    "PreCommit": [
      {
        "command": "semgrep --config auto --error --quiet",
        "blocking": true
      }
    ]
  }
}
```

### Bandit (Python-specific)

```yaml
repos:
  - repo: https://github.com/PyCQA/bandit
    rev: 1.8.0
    hooks:
      - id: bandit
        args: [-c, pyproject.toml]
        additional_dependencies: ["bandit[toml]"]
```

## Combined Security Pre-Commit Config

```yaml
repos:
  # Secret detection
  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.21.2
    hooks:
      - id: gitleaks

  # Common file checks
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v5.0.0
    hooks:
      - id: detect-private-key
      - id: check-added-large-files
        args: [--maxkb=500]

  # SAST
  - repo: https://github.com/semgrep/semgrep
    rev: v1.96.0
    hooks:
      - id: semgrep
        args: [--config, auto, --error]
```

## CI Integration

Run the same checks in CI to catch anything that bypasses local hooks:

```yaml
# GitHub Actions
- name: Security Scan
  run: |
    gitleaks detect --source . --no-banner
    semgrep --config auto --error --quiet
```
