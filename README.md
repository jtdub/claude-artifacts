# claude-artifacts

A curated collection of [Claude Code](https://docs.anthropic.com/en/docs/claude-code) artifacts — CLAUDE.md templates, skills, hooks, settings, and guides — for enforcing best practices in security, efficiency, and code quality across projects.

## Quick Start

```bash
# Clone the repo
git clone https://github.com/jtdub/claude-artifacts.git
cd claude-artifacts

# Bootstrap a project (auto-detects language)
./bootstrap.sh --all /path/to/your/project

# Or specify a language
./bootstrap.sh --lang python --all /path/to/your/project

# Preview without making changes
./bootstrap.sh --dry-run /path/to/your/project
```

The bootstrap script creates a `CLAUDE.md`, `.editorconfig`, `.claude/settings.json` with pre-commit hooks, and language-specific linting configs — all tailored to your project's detected language.

## What's Included

### CLAUDE.md Templates

Drop-in project configuration templates for **8 languages/platforms**, covering code style, testing, error handling, security, and conventions:

| Template | Key Tools |
|----------|-----------|
| [Python](claude-md-templates/python.md) | ruff, pytest, mypy, uv |
| [TypeScript](claude-md-templates/typescript.md) | ESLint, Prettier, Vitest, Zod |
| [Go](claude-md-templates/go.md) | golangci-lint, go test, go vet |
| [Rust](claude-md-templates/rust.md) | clippy, rustfmt, cargo-audit, thiserror |
| [Swift](claude-md-templates/swift.md) | SwiftLint, swift-format, XCTest, Swift Testing |
| [SwiftUI iOS](claude-md-templates/swiftui-ios.md) | SwiftUI, MVVM, SwiftData/GRDB, SwiftLint, XcodeGen |
| [C++](claude-md-templates/cpp.md) | clang-format, clang-tidy, CMake, Google Test |
| [C](claude-md-templates/c.md) | clang-format, cppcheck, Valgrind, Unity |

### Skills

Reusable Claude Code skill definitions:

| Skill | Description |
|-------|-------------|
| [Security Audit](skills/security-audit.md) | OWASP-style codebase audit with severity-rated findings |
| [PR Workflow](skills/pr-workflow.md) | Branch creation through self-review checklist |
| [Changelog](skills/changelog.md) | Keep a Changelog format with semver suggestions |
| [Dependency Check](skills/dependency-check.md) | Vulnerability, outdated, and license auditing |
| [Test Coverage](skills/test-coverage.md) | Coverage analysis with prioritized test suggestions |
| [Project Setup](skills/project-setup.md) | Auto-detect language and bootstrap conventions |
| [Update Artifacts](skills/update-artifacts.md) | Check for and pull latest artifact updates |
| [Update Plugins](skills/update-plugins.md) | Update installed Claude Code marketplace plugins |

### Hooks

Claude Code hook configurations for automated quality gates:

- [**Lint & Format**](hooks/pre-commit/lint-format.md) — Pre-commit formatting and linting with pre-commit framework configs
- [**Security Scan**](hooks/pre-commit/security-scan.md) — Pre-commit secret detection (gitleaks, detect-secrets, Semgrep)
- [**Auto-Test**](hooks/post-save/auto-test.md) — Post-save hooks to run relevant tests automatically

### Settings

Example `.claude/settings.json` configurations:

- [**security.json**](settings/security.json) — Secret prevention, parameterized queries, unsafe function blocking
- [**efficiency.json**](settings/efficiency.json) — Parallel tooling, caching, incremental builds
- [**best-practices.json**](settings/best-practices.json) — Code style, testing, documentation, git workflow

### Guides

In-depth reference material:

- [**Security**](guides/security.md) — OWASP Top 10 with code examples, secret management, language-specific pitfalls
- [**Testing**](guides/testing.md) — Test pyramid, mocking strategies, property-based testing, CI integration
- [**Debugging**](guides/debugging.md) — Systematic methodology, common patterns, language-specific tools, git bisect
- [**Architecture**](guides/architecture.md) — Monolith vs microservices, API design, caching, 12-factor app

### Snippets

Copy-paste-ready configurations:

- [**GitHub Actions**](snippets/ci-cd/github-actions.md) — CI workflows for Python, Node, Go, Rust + security + release
- [**Docker**](snippets/ci-cd/docker.md) — Multi-stage Dockerfiles, security hardening, compose for dev
- [**Xcode GitHub Actions**](snippets/ci-cd/xcode-github-actions.md) — iOS/macOS CI workflows (simulator discovery, XcodeGen, multi-platform)
- [**Linting Configs**](snippets/linting/configs.md) — ruff, ESLint, Biome, golangci-lint, clippy, EditorConfig
- [**clang-format**](snippets/linting/clang-format) / [**clang-tidy**](snippets/linting/clang-tidy) — Ready-to-use C/C++ configs
- [**swiftlint.yml**](snippets/linting/swiftlint.yml) — Baseline SwiftLint config for iOS/Swift projects

### Recommended Plugins

Claude Code marketplace plugins that complement these artifacts:

| Category | Plugin | Description |
|----------|--------|-------------|
| **Must-Have** | commit-commands | Git commit, push, and PR workflows |
| **Must-Have** | code-review | Code review for pull requests |
| **Must-Have** | claude-md-management | CLAUDE.md file management and improvement |
| **Must-Have** | claude-code-setup | Analyze codebases, recommend Claude Code automations |
| **Must-Have** | skill-creator | Create, modify, and test skills |
| **Recommended** | code-simplifier | Simplify and refine code for clarity |
| **Recommended** | huggingface-skills | Hugging Face Hub operations, model training, datasets |
| **Design** | frontend-design | Production-grade frontend interfaces |
| **Workflow** | ralph-loop | Run recurring prompts on intervals |
| **Language** | swift-lsp | Swift language server integration |
| **Language** | clangd-lsp | C/C++ language server integration |

Install all recommended plugins:
```bash
for plugin in commit-commands code-review claude-md-management claude-code-setup \
  skill-creator code-simplifier huggingface-skills frontend-design ralph-loop; do
  claude plugin install "$plugin"
done
```

Update all installed plugins:
```bash
./update-plugins.sh
```

## Usage

### Option 1: Bootstrap Script (Recommended)

```bash
./bootstrap.sh --lang python --all /path/to/project
```

This creates everything in one command. Use `--dry-run` to preview.

### Option 2: Manual Copy

```bash
# Copy a CLAUDE.md template
cp claude-md-templates/go.md /path/to/project/CLAUDE.md

# Copy skills
mkdir -p /path/to/project/.claude/skills
cp skills/security-audit.md /path/to/project/.claude/skills/

# Copy linting configs (C/C++)
cp snippets/linting/clang-format /path/to/project/.clang-format
cp snippets/linting/clang-tidy /path/to/project/.clang-tidy
```

### Keeping Up to Date

```bash
cd /path/to/claude-artifacts
git pull origin main

# Re-run bootstrap (skips existing files)
./bootstrap.sh --all /path/to/your/project
```

## Contributing

1. Fork the repo
2. Create a feature branch (`feat/add-kotlin-template`)
3. Follow the conventions in the existing templates
4. Submit a pull request

## License

[MIT](LICENSE)
