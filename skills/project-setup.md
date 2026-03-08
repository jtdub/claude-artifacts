# Skill: Project Setup

## Trigger

Use when the user asks to set up Claude Code best practices in a project, initialize a CLAUDE.md, or bootstrap a new project with conventions. Also trigger on:
- "set up claude for this project"
- "initialize CLAUDE.md"
- "bootstrap project conventions"
- "add best practices to this project"
- "configure claude code for this repo"

## Instructions

### Step 1: Detect the Project Language and Framework

Scan the project root for language indicators:

| File | Language |
|------|----------|
| `pyproject.toml`, `setup.py`, `requirements.txt`, `Pipfile` | Python |
| `tsconfig.json`, `package.json` (with TS deps) | TypeScript |
| `package.json` (without TS) | JavaScript |
| `go.mod` | Go |
| `Cargo.toml` | Rust |
| `Package.swift`, `*.xcodeproj` | Swift |
| `CMakeLists.txt` + `*.cpp`/`*.hpp` files | C++ |
| `CMakeLists.txt` + `*.c`/`*.h` files (no C++) | C |

Also detect:
- **Frameworks**: FastAPI, Django, Express, Next.js, Gin, Actix, SwiftUI, etc.
- **Test frameworks**: pytest, vitest, jest, go test, cargo test, XCTest, gtest, etc.
- **Package managers**: uv, pip, pnpm, npm, yarn, cargo, etc.
- **CI/CD**: GitHub Actions, GitLab CI, etc.
- **Existing CLAUDE.md**: Check if one already exists

### Step 2: Check for claude-artifacts Repo

Check if the claude-artifacts repo is available locally:

```bash
# Common locations to check
ls ~/Documents/code/claude-artifacts/bootstrap.sh 2>/dev/null
ls ~/code/claude-artifacts/bootstrap.sh 2>/dev/null
ls ~/claude-artifacts/bootstrap.sh 2>/dev/null
```

If found, use the bootstrap script:
```bash
/path/to/claude-artifacts/bootstrap.sh --lang <detected-language> --all .
```

If not found, generate the CLAUDE.md content directly based on the detected stack.

### Step 3: Generate or Customize CLAUDE.md

If generating from scratch (no bootstrap script), create a CLAUDE.md with:

1. **Project Overview** — Fill in based on README.md or package metadata
2. **Language & Runtime** — Based on detected version files
3. **Dependencies** — Based on detected package manager
4. **Code Style & Linting** — Based on existing configs or language defaults
5. **Testing** — Based on detected test framework and existing tests
6. **Project Structure** — Based on actual directory layout
7. **Error Handling** — Language-appropriate patterns
8. **Security** — Language-specific security rules
9. **Git Workflow** — Based on existing branch conventions

If using the bootstrap template, customize it:
- Fill in the Project Overview
- Adjust tool versions to match what's actually installed
- Remove sections that don't apply
- Add project-specific conventions

### Step 4: Set Up Hooks (if requested)

Create `.claude/settings.json` with hooks appropriate for the detected language:
- Pre-commit: lint, format, secret scan
- Optionally: dependency audit

### Step 5: Set Up Linting Configs (if missing)

If the project lacks linting configuration:
- **Python**: Suggest `pyproject.toml` with ruff config
- **TypeScript**: Suggest `eslint.config.js` + `.prettierrc`
- **Go**: Suggest `.golangci.yml`
- **Rust**: Suggest `clippy.toml` + `rustfmt.toml`
- **C/C++**: Copy `.clang-format` and `.clang-tidy`
- **Swift**: Suggest `.swiftlint.yml`

### Step 6: Report What Was Done

Output a summary:
```
Project Setup Complete
======================
Language: Python (FastAPI)
Created:
  - CLAUDE.md (customized for your project)
  - .claude/settings.json (pre-commit hooks)
  - .editorconfig

Existing configs preserved:
  - pyproject.toml (already has ruff config)

Recommendations:
  - Add pytest-cov to dev dependencies for coverage
  - Consider adding pre-commit framework: pip install pre-commit
```
