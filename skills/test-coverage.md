# Skill: Test Coverage Analysis

## Trigger

Use when the user asks to analyze, improve, or report on test coverage. Also trigger on:
- "check test coverage"
- "what code isn't tested"
- "improve test coverage"
- "find untested code"
- "coverage report"

## Instructions

### Step 1: Run Coverage Analysis

Detect the project language and run the appropriate coverage tool:

#### Python
```bash
pytest --cov=src --cov-report=term-missing --cov-report=html
# Or with coverage.py directly:
coverage run -m pytest && coverage report -m
```

#### Node.js / TypeScript
```bash
# Vitest
vitest run --coverage
# Jest
jest --coverage
# Or with c8/nyc
c8 npm test
```

#### Go
```bash
go test -coverprofile=coverage.out ./...
go tool cover -func=coverage.out
# HTML report:
go tool cover -html=coverage.out -o coverage.html
```

#### Rust
```bash
# Install if needed: cargo install cargo-tarpaulin
cargo tarpaulin --out Html --output-dir coverage/
# Or with llvm-cov:
cargo llvm-cov --html
```

### Step 2: Identify Coverage Gaps

Analyze the coverage report to find:

1. **Completely untested files** — files with 0% coverage
2. **Low-coverage files** — files below the project threshold (default: 80%)
3. **Untested functions/methods** — public API surface that lacks tests
4. **Uncovered branches** — conditional logic where only one path is tested
5. **Error handling paths** — catch blocks, error returns, fallback logic

### Step 3: Prioritize What to Test

Focus on high-value coverage gaps in this order:

1. **Security-sensitive code** — authentication, authorization, input validation, crypto
2. **Data mutation paths** — database writes, file modifications, state changes
3. **Public API surface** — exported functions, HTTP endpoints, CLI commands
4. **Error handling** — what happens when things go wrong
5. **Edge cases** — boundary values, empty inputs, concurrent access
6. **Complex logic** — functions with high cyclomatic complexity

**Do NOT prioritize**:
- Trivial getters/setters
- Generated code
- Configuration/boilerplate
- Third-party library wrappers (test integration, not the library)

### Step 4: Suggest Test Cases

For each uncovered area, suggest specific test cases:

```markdown
### Suggested Tests for `src/auth/login.py`

**Function: `authenticate_user(email, password)`** (currently 40% covered)

Missing coverage:
1. **Invalid email format** — verify validation error is returned
2. **Account locked after N failed attempts** — test lockout logic
3. **Expired password** — verify forced password reset flow
4. **SQL injection in email** — confirm parameterized queries prevent injection
5. **Concurrent login attempts** — verify race condition handling

**Function: `generate_token(user)`** (currently 0% covered)

Suggested tests:
1. **Valid user produces valid JWT** — decode and verify claims
2. **Token expiration is set correctly** — check `exp` claim
3. **Token includes required claims** — verify `sub`, `iat`, `roles`
4. **Invalid user raises error** — None/deleted user handling
```

### Step 5: Generate Test Skeletons (if requested)

Provide ready-to-fill test templates for the suggested tests:

#### Python Example
```python
class TestAuthenticateUser:
    def test_valid_credentials_returns_user(self, db_session):
        user = create_test_user(email="test@example.com", password="secure123")
        result = authenticate_user("test@example.com", "secure123")
        assert result.id == user.id

    def test_invalid_email_format_raises_validation_error(self):
        with pytest.raises(ValidationError, match="invalid email"):
            authenticate_user("not-an-email", "password")

    def test_wrong_password_returns_none(self, db_session):
        create_test_user(email="test@example.com", password="secure123")
        result = authenticate_user("test@example.com", "wrong")
        assert result is None

    def test_account_locks_after_max_attempts(self, db_session):
        create_test_user(email="test@example.com", password="secure123")
        for _ in range(5):
            authenticate_user("test@example.com", "wrong")
        with pytest.raises(AccountLockedError):
            authenticate_user("test@example.com", "secure123")
```

## Output Format

```markdown
## Test Coverage Report

### Overall Coverage: XX%

### Coverage by Module

| Module | Coverage | Lines Missed | Priority |
|--------|----------|-------------|----------|
| src/auth/ | 45% | 120/218 | HIGH |
| src/api/  | 72% | 45/160 | MEDIUM |
| src/utils/| 91% | 8/90  | LOW |

### High-Priority Gaps

1. **`src/auth/login.py`** (40% covered)
   - `authenticate_user()` — missing error path tests
   - `generate_token()` — completely untested

2. **`src/api/users.py`** (55% covered)
   - `delete_user()` — missing authorization check tests
   - `update_profile()` — missing validation tests

### Suggested Test Cases
(see Step 4 output above)

### Recommendations
- Add X tests to reach 80% coverage on critical modules
- Focus on error handling paths in authentication module
- Add integration tests for database transaction rollbacks
```
