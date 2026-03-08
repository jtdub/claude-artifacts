# Skill: Changelog Generator

## Trigger

Use when the user asks to generate, update, or manage a changelog. Also trigger on:
- "update the changelog"
- "what changed since last release"
- "generate release notes"
- "prepare for release"

## Instructions

### Step 1: Determine the Version Range

1. Find the latest tag/release:
   ```bash
   git describe --tags --abbrev=0
   ```
2. If no tags exist, use the initial commit as the starting point
3. Get all commits since that tag:
   ```bash
   git log <last-tag>..HEAD --oneline --no-merges
   ```

### Step 2: Categorize Changes

Parse commit messages and categorize into Keep a Changelog sections:

| Category | Commit Prefixes | Description |
|----------|----------------|-------------|
| **Added** | `feat:`, `feature:` | New features and capabilities |
| **Changed** | `refactor:`, `perf:`, `style:` | Changes to existing functionality |
| **Deprecated** | `deprecate:` | Features marked for removal |
| **Removed** | commits that delete features/APIs | Removed features |
| **Fixed** | `fix:`, `bugfix:` | Bug fixes |
| **Security** | `security:`, `fix(security):` | Security-related changes |

Commits with `chore:`, `ci:`, `build:`, `docs:`, `test:` are typically excluded from user-facing changelogs unless they have significant impact.

### Step 3: Suggest Version Bump

Based on the changes, suggest a semantic version:

- **MAJOR** (X.0.0): Breaking changes present (look for `BREAKING CHANGE:` in commit footers or `!` after type)
- **MINOR** (0.X.0): New features added, no breaking changes
- **PATCH** (0.0.X): Only bug fixes and non-user-facing changes

### Step 4: Generate Changelog Entry

Follow the [Keep a Changelog](https://keepachangelog.com/) format:

```markdown
## [X.Y.Z] - YYYY-MM-DD

### Added
- Description of new feature ([#PR](link)) — @author

### Changed
- Description of change ([#PR](link)) — @author

### Deprecated
- Description of deprecation ([#PR](link))

### Removed
- Description of removal ([#PR](link))

### Fixed
- Description of fix ([#PR](link)) — @author

### Security
- Description of security fix ([#PR](link)) — @author
```

**Rules**:
- Each entry is a complete sentence starting with a verb (Add, Fix, Remove, Update, etc.)
- Include PR/issue links where available
- Group related changes into single entries
- Most important changes first within each section
- Write for the end user — explain impact, not implementation details

### Step 5: Update CHANGELOG.md

1. If `CHANGELOG.md` exists, insert the new entry below the `# Changelog` header and above the previous version
2. If `CHANGELOG.md` doesn't exist, create it with the standard header:

```markdown
# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [X.Y.Z] - YYYY-MM-DD
...
```

3. Update comparison links at the bottom:
```markdown
[Unreleased]: https://github.com/owner/repo/compare/vX.Y.Z...HEAD
[X.Y.Z]: https://github.com/owner/repo/compare/vPREVIOUS...vX.Y.Z
```

### Example Output

```markdown
## [2.1.0] - 2025-01-15

### Added
- User profile avatar upload with automatic resizing (#142)
- Rate limiting on authentication endpoints (#138)

### Fixed
- Search results now correctly handle special characters (#145)
- Memory leak in WebSocket connection pool (#141)

### Security
- Upgrade `jsonwebtoken` to 9.x to fix CVE-2024-XXXX (#147)
```
