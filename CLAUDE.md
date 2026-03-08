# Claude Artifacts

A curated collection of Claude Code artifacts — CLAUDE.md templates, skills, hooks, settings, and guides — embodying best practices for security, efficiency, and code quality.

## Quick Start

The fastest way to set up a project:

```bash
# Auto-detect language and bootstrap everything
./bootstrap.sh --all /path/to/your/project

# Or specify a language explicitly
./bootstrap.sh --lang python --all /path/to/your/project

# Just the CLAUDE.md template (no hooks/settings)
./bootstrap.sh --lang go /path/to/your/project
```

## Repository Structure

```
claude-artifacts/
├── CLAUDE.md                    # This file
├── bootstrap.sh                 # Project setup script
├── claude-md-templates/         # Drop-in CLAUDE.md templates by language
│   ├── python.md
│   ├── typescript.md
│   ├── go.md
│   ├── rust.md
│   ├── swift.md
│   ├── swiftui-ios.md
│   ├── cpp.md
│   └── c.md
├── update-plugins.sh            # Plugin update script
├── skills/                      # Reusable Claude Code skill definitions
│   ├── security-audit.md
│   ├── pr-workflow.md
│   ├── changelog.md
│   ├── dependency-check.md
│   ├── test-coverage.md
│   ├── project-setup.md
│   ├── update-artifacts.md
│   └── update-plugins.md
├── hooks/                       # Hook configurations
│   ├── pre-commit/
│   │   ├── lint-format.md
│   │   └── security-scan.md
│   └── post-save/
│       └── auto-test.md
├── settings/                    # Claude Code settings examples
│   ├── security.json
│   ├── efficiency.json
│   └── best-practices.json
├── guides/                      # In-depth reference guides
│   ├── security.md
│   ├── testing.md
│   ├── debugging.md
│   └── architecture.md
└── snippets/                    # Copy-paste-ready configurations
    ├── ci-cd/
    │   ├── github-actions.md
    │   ├── xcode-github-actions.md
    │   └── docker.md
    └── linting/
        ├── configs.md
        ├── clang-format
        ├── clang-tidy
        └── swiftlint.yml
```

## Usage

### Bootstrap Script (Recommended)

The `bootstrap.sh` script auto-detects your project language and sets up:
- `CLAUDE.md` — Language-specific template
- `.claude/settings.json` — Pre-commit hooks (lint, format, secret scan)
- `.editorconfig` — Cross-editor formatting
- `.clang-format` / `.clang-tidy` — For C/C++ projects
- `.swiftlint.yml` — For Swift/iOS projects

```bash
./bootstrap.sh --help              # See all options
./bootstrap.sh                     # Auto-detect in current dir
./bootstrap.sh --lang rust --all . # Specify language, copy everything
./bootstrap.sh --dry-run .         # Preview without changes
```

### Manual Setup

#### CLAUDE.md Templates

Copy the relevant template into your project root as `CLAUDE.md` and customize:

```bash
cp claude-md-templates/python.md /path/to/your/project/CLAUDE.md
```

#### Skills

Copy skill definitions into your project's `.claude/skills/` directory:

```bash
mkdir -p /path/to/your/project/.claude/skills
cp skills/security-audit.md /path/to/your/project/.claude/skills/
```

#### Hooks

Hook configurations can be added to your `.claude/settings.json`. Each hook file includes ready-to-use JSON configuration and setup instructions.

#### Settings

Settings files are example `.claude/settings.json` configurations. Merge the relevant sections into your project settings.

### Keeping Up to Date

Use the `update-artifacts` skill or manually pull:

```bash
cd /path/to/claude-artifacts
git pull origin main
# Re-run bootstrap (skips existing files)
./bootstrap.sh --all /path/to/your/project
```

### Plugin Management

Update all installed Claude Code plugins:

```bash
./update-plugins.sh              # Update all plugins
./update-plugins.sh --list       # List installed plugins
./update-plugins.sh --dry-run    # Preview without changes
```

## Principles

1. **Security first** — Every artifact considers security implications
2. **Practical over theoretical** — All content is ready to use, not academic
3. **Language-aware** — Guidance is tailored per ecosystem, not generic
4. **Minimal by default** — Start lean, add complexity only when needed
5. **Opinionated but flexible** — Strong defaults with clear customization points
