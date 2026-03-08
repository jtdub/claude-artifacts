# Post-Save Hook: Auto-Test

Automatically run relevant tests when files are saved, providing fast feedback during development.

## Claude Code Hook Configuration

Add to your `.claude/settings.json`:

### Python
```json
{
  "hooks": {
    "PostSave": [
      {
        "command": "pytest --tb=short -q --no-header -x ${FILE} 2>/dev/null || pytest --tb=short -q --no-header -x tests/ -k $(basename ${FILE} .py) 2>/dev/null || true",
        "blocking": false
      }
    ]
  }
}
```

### JavaScript / TypeScript
```json
{
  "hooks": {
    "PostSave": [
      {
        "command": "npx vitest run --reporter=verbose ${FILE%.ts}.test.ts 2>/dev/null || npx vitest run --reporter=verbose --related ${FILE} 2>/dev/null || true",
        "blocking": false
      }
    ]
  }
}
```

### Go
```json
{
  "hooks": {
    "PostSave": [
      {
        "command": "go test -v -run '' $(dirname ${FILE})/... -count=1 2>/dev/null || true",
        "blocking": false
      }
    ]
  }
}
```

### Rust
```json
{
  "hooks": {
    "PostSave": [
      {
        "command": "cargo test --lib 2>/dev/null || true",
        "blocking": false
      }
    ]
  }
}
```

## Smart Test Selection

Instead of running the full test suite, target only affected tests:

### By File Mapping

Convention-based test discovery:

| Source File | Test File |
|------------|-----------|
| `src/auth/login.py` | `tests/auth/test_login.py` |
| `src/components/Button.tsx` | `src/components/Button.test.tsx` |
| `internal/handler/user.go` | `internal/handler/user_test.go` |
| `src/config.rs` | Unit tests in same file |

### By Dependency Graph

Tools that find tests affected by a change:

- **Python**: `pytest --picked` (runs tests for modified files)
- **Vitest**: `vitest run --related <file>` (uses module graph)
- **Jest**: `jest --findRelatedTests <file>`
- **Go**: `go test ./path/to/package/...` (package-level)

### By Test Tags/Markers

Run fast tests on save, full suite on commit:

```python
# Mark slow tests
@pytest.mark.slow
def test_full_integration():
    ...

# Post-save: only fast tests
# pytest -m "not slow" --tb=short -q
```

## Configuration Tips

- Set `blocking: false` — don't block editing while tests run
- Use `|| true` to prevent non-zero exit codes from disrupting workflow
- Keep test output concise (`--tb=short`, `--no-header`, `-q`)
- Only run unit tests on save — save integration/e2e tests for pre-commit
- Consider test execution time — if tests take > 5 seconds, narrow the scope
