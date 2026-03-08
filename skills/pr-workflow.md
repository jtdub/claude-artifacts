# Skill: PR Workflow

## Trigger

Use when the user asks to create a pull request, submit changes for review, or run a full PR workflow. Also trigger on:
- "create a PR"
- "submit for review"
- "open a pull request"
- "PR workflow"

## Instructions

### Step 1: Assess Current State

1. Run `git status` to check for uncommitted changes
2. Run `git diff` to review staged and unstaged changes
3. Identify the base branch (usually `main` or `develop`)
4. Check if a feature branch already exists or needs to be created

### Step 2: Create Branch (if needed)

Use conventional branch naming:

```
<type>/<short-description>

Types:
  feat/     — New feature
  fix/      — Bug fix
  refactor/ — Code refactoring
  docs/     — Documentation
  test/     — Test additions/changes
  chore/    — Build, CI, dependency updates
  perf/     — Performance improvement
```

Examples: `feat/user-authentication`, `fix/null-pointer-in-parser`, `refactor/extract-config-module`

### Step 3: Pre-commit Quality Checks

Before committing, run the project's quality tools:

1. **Format code** — Run the project's formatter (ruff, prettier, gofmt, rustfmt)
2. **Lint** — Run the project's linter and fix any issues
3. **Type check** — Run type checker if applicable (mypy, tsc, etc.)
4. **Tests** — Run the test suite, at minimum the tests related to changed code

If any check fails, fix the issue before proceeding.

### Step 4: Stage and Commit

Stage only relevant files — avoid `git add -A`. Review what's being staged.

Write commit messages using conventional commits:

```
<type>(<optional scope>): <description>

[optional body explaining the "why"]

[optional footer with breaking changes or issue references]
```

**Types**: `feat`, `fix`, `refactor`, `docs`, `test`, `chore`, `perf`, `ci`, `style`, `build`

**Rules**:
- Subject line: imperative mood, lowercase, no period, under 72 characters
- Body: explain motivation and contrast with previous behavior
- Reference issues: `Closes #123` or `Fixes #456`

**Examples**:
```
feat(auth): add JWT token refresh endpoint

Users were getting logged out after token expiry with no way to
refresh. This adds a /auth/refresh endpoint that issues a new
token using a valid refresh token.

Closes #234
```

```
fix: prevent SQL injection in user search

The search query was using string interpolation. Switched to
parameterized queries.
```

### Step 5: Push and Create PR

1. Push the branch: `git push -u origin <branch-name>`
2. Create the PR with a structured description:

```markdown
## Summary
<!-- 1-3 bullet points describing what this PR does and why -->

## Changes
<!-- List the key changes made -->
-
-
-

## Test Plan
<!-- How were these changes tested? -->
- [ ] Unit tests added/updated
- [ ] Integration tests pass
- [ ] Manual testing performed
- [ ] Edge cases considered

## Breaking Changes
<!-- List any breaking changes, or "None" -->

## Related Issues
<!-- Link to related issues: Closes #123, Related to #456 -->
```

### Step 6: Self-Review Checklist

Before marking the PR as ready, verify:

- [ ] **Scope**: PR does one thing — not a mix of unrelated changes
- [ ] **Size**: PR is reviewable (under 400 lines changed, ideally under 200)
- [ ] **Tests**: New/changed behavior has corresponding tests
- [ ] **Security**: No hardcoded secrets, no injection vulnerabilities, input validated
- [ ] **Error handling**: Errors are handled, not swallowed
- [ ] **Naming**: Variables, functions, and files have clear, consistent names
- [ ] **No debug code**: Remove `console.log`, `print()`, `TODO` hacks, commented-out code
- [ ] **Documentation**: Public APIs documented, non-obvious logic commented
- [ ] **Dependencies**: No unnecessary new dependencies added
- [ ] **Backwards compatibility**: Existing functionality not broken (or breaking change documented)
