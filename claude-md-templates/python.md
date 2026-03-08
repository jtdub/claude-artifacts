# CLAUDE.md — Python Project Template

## Project Overview

<!-- Brief description of what this project does -->

## Language & Runtime

- Python 3.11+ required
- Use `uv` for dependency management and virtual environments (fallback: `venv` + `pip`)
- All code must be compatible with the minimum supported Python version

## Dependencies

- Defined in `pyproject.toml` — never use `requirements.txt` as the source of truth
- Pin all direct dependencies to exact versions or compatible ranges (`~=`)
- Run `uv lock` (or `pip-compile`) to generate a lock file
- Never add dependencies without checking for existing alternatives in the project

## Code Style & Linting

- **Formatter**: `ruff format` (line length: 88)
- **Linter**: `ruff check` with autofix enabled
- Run before every commit: `ruff check --fix . && ruff format .`
- No linter warnings allowed in CI — treat warnings as errors

### Naming Conventions

- `snake_case` for functions, methods, variables, modules
- `PascalCase` for classes
- `UPPER_SNAKE_CASE` for constants
- Private members prefixed with `_`

## Type Hints

- Required on all public functions, methods, and class attributes
- Use `from __future__ import annotations` for modern syntax
- Use `typing` module types where needed (`Optional`, `Union`, `TypeAlias`)
- Run `mypy --strict` or `pyright` in CI

## Testing

- **Framework**: `pytest`
- **Run tests**: `pytest -xvs` for development, `pytest --tb=short` in CI
- **Coverage**: `pytest --cov=src --cov-report=term-missing`
- Test files mirror source structure: `src/foo/bar.py` → `tests/foo/test_bar.py`
- Name tests descriptively: `test_<function>_<scenario>_<expected_result>`
- Use fixtures over setup/teardown methods
- Use `pytest.mark.parametrize` for table-driven tests
- Minimum coverage target: 80% for new code

## Project Structure

```
project/
├── pyproject.toml
├── src/
│   └── package_name/
│       ├── __init__.py
│       ├── main.py
│       └── ...
├── tests/
│   ├── conftest.py
│   └── ...
├── CLAUDE.md
└── README.md
```

## Error Handling

- Use specific exception types — never bare `except:`
- Create custom exceptions inheriting from project base exception
- Always include context in error messages
- Use `raise ... from err` to preserve exception chains
- Log exceptions at the boundary where they are handled, not where they are raised

```python
# Good
raise ValueError(f"Invalid user ID: {user_id}") from original_error

# Bad
raise Exception("something went wrong")
```

## Logging

- Use `logging` module — never `print()` for operational output
- Configure logging once at application entry point
- Use structured logging where possible (`structlog` or JSON formatter)
- Log levels: DEBUG for development, INFO for operational events, WARNING for recoverable issues, ERROR for failures
- Never log secrets, tokens, passwords, or PII

## Security

- **Never** use `eval()`, `exec()`, or `__import__()` with user input
- **Never** use `pickle` to deserialize untrusted data
- **Always** use parameterized queries for database access — no string formatting in SQL
- **Always** validate and sanitize all external input (user input, API responses, file contents)
- **Never** hardcode secrets — use environment variables or a secrets manager
- Use `secrets` module for generating tokens, not `random`
- Set restrictive file permissions when writing sensitive data
- Use `subprocess` with `shell=False` and explicit argument lists

```python
# Good
cursor.execute("SELECT * FROM users WHERE id = %s", (user_id,))

# Bad — SQL injection
cursor.execute(f"SELECT * FROM users WHERE id = {user_id}")
```

## Imports

- Standard library → third-party → local imports (separated by blank lines)
- Use absolute imports, not relative (unless within a package for internal modules)
- No wildcard imports (`from module import *`)
- `ruff` enforces import sorting (isort-compatible)

## Documentation

- Docstrings on all public modules, classes, and functions (Google style)
- Keep docstrings concise — document the "why", not the obvious "what"
- Update docstrings when changing function behavior

## Git Workflow

- Branch naming: `type/short-description` (e.g., `feat/user-auth`, `fix/null-pointer`)
- Commit messages: conventional commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`)
- Squash merge feature branches
