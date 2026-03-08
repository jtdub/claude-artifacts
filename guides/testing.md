# Testing Best Practices Guide

A practical reference for writing tests that catch real bugs without slowing you down.

---

## Table of Contents

1. [The Test Pyramid](#the-test-pyramid)
2. [What to Test and What Not to Test](#what-to-test-and-what-not-to-test)
3. [Mocking Strategies and Anti-Patterns](#mocking-strategies-and-anti-patterns)
4. [Table-Driven Tests](#table-driven-tests)
5. [Property-Based Testing](#property-based-testing)
6. [Test Naming Conventions](#test-naming-conventions)
7. [CI Integration](#ci-integration)
8. [Coverage Targets](#coverage-targets)

---

## The Test Pyramid

```
         /  E2E  \          Few, slow, expensive
        /----------\
       / Integration \      Moderate count
      /----------------\
     /    Unit Tests     \  Many, fast, cheap
    /____________________\
```

### Unit Tests

Test a single function or class in isolation. No network, no database, no filesystem.

```python
# Function under test
def calculate_discount(price: float, tier: str) -> float:
    rates = {"bronze": 0.05, "silver": 0.10, "gold": 0.15}
    rate = rates.get(tier, 0)
    return round(price * (1 - rate), 2)

# Unit test
def test_calculate_discount_gold():
    assert calculate_discount(100.0, "gold") == 85.0

def test_calculate_discount_unknown_tier():
    assert calculate_discount(100.0, "platinum") == 100.0

def test_calculate_discount_zero_price():
    assert calculate_discount(0, "gold") == 0
```

**Characteristics:**
- Execute in milliseconds.
- No external dependencies.
- Should make up 70-80% of your test suite.
- Run on every file save during development.

### Integration Tests

Test that components work together: your code with a real database, a real API client with a test server, or multiple modules interacting.

```python
# Integration test with a real database (using a test container)
import pytest
from testcontainers.postgres import PostgresContainer

@pytest.fixture(scope="module")
def db():
    with PostgresContainer("postgres:16") as pg:
        engine = create_engine(pg.get_connection_url())
        Base.metadata.create_all(engine)
        yield Session(engine)

def test_create_and_retrieve_user(db):
    user = User(email="test@example.com", name="Test User")
    db.add(user)
    db.commit()

    found = db.query(User).filter_by(email="test@example.com").first()
    assert found is not None
    assert found.name == "Test User"
```

**Characteristics:**
- Seconds to run, not milliseconds.
- Test real interactions (DB queries, HTTP calls, file I/O).
- Should make up 15-25% of your test suite.
- Run on every PR and merge.

### End-to-End (E2E) Tests

Test complete user flows through the entire system.

```python
# Playwright E2E test
from playwright.sync_api import expect

def test_user_registration_flow(page):
    page.goto("/register")
    page.fill("#email", "newuser@example.com")
    page.fill("#password", "SecureP@ss123")
    page.fill("#confirm-password", "SecureP@ss123")
    page.click("button[type=submit]")

    # Should redirect to dashboard
    expect(page).to_have_url("/dashboard")
    expect(page.locator(".welcome-message")).to_contain_text("Welcome")
```

**Characteristics:**
- Slowest tests (seconds to minutes each).
- Most brittle -- break when UI changes.
- Cover critical business flows only.
- Should make up 5-10% of your test suite.
- Run on merge to main or on a schedule.

---

## What to Test and What Not to Test

### Test These

| Category                  | Example                                              |
|---------------------------|------------------------------------------------------|
| Business logic            | Pricing calculations, eligibility rules, workflows   |
| Edge cases                | Empty inputs, boundary values, overflow              |
| Error handling            | Invalid inputs, network failures, timeouts           |
| Security-sensitive paths  | Authentication, authorization, input validation      |
| Data transformations      | Serialization, parsing, format conversions           |
| State transitions         | Order status changes, account lifecycle              |
| Regression bugs           | Write a test for every bug you fix                   |

### Do Not Test These

| Category                    | Why                                                 |
|-----------------------------|-----------------------------------------------------|
| Language built-ins          | `len()`, `sort()` already work                      |
| Framework internals         | Django ORM, Express routing are already tested       |
| Trivial getters/setters     | No logic to verify                                  |
| Private implementation      | Test behavior, not internal structure                |
| Third-party library logic   | Not your responsibility                             |
| Exact log messages          | Brittle; test that logging occurs, not exact text   |

### The Litmus Test

Ask: "If this test fails, does it mean there is a real bug in my code?" If the answer is no, reconsider the test.

---

## Mocking Strategies and Anti-Patterns

### When to Mock

Mock external systems that are slow, expensive, or non-deterministic:
- HTTP APIs (use `responses`, `httpx_mock`, `nock`)
- Databases (only in unit tests; use real DBs in integration tests)
- Time/clocks (use `freezegun` or dependency injection)
- File systems (sparingly; prefer temp directories)

### Good Mocking

```python
# Mock an external API call
from unittest.mock import patch

def get_weather(city: str) -> dict:
    response = requests.get(f"https://api.weather.com/{city}")
    response.raise_for_status()
    return response.json()

@patch("myapp.weather.requests.get")
def test_get_weather_success(mock_get):
    mock_get.return_value.json.return_value = {"temp": 72, "condition": "sunny"}
    mock_get.return_value.raise_for_status = lambda: None

    result = get_weather("austin")

    assert result["temp"] == 72
    mock_get.assert_called_once_with("https://api.weather.com/austin")

@patch("myapp.weather.requests.get")
def test_get_weather_api_failure(mock_get):
    mock_get.return_value.raise_for_status.side_effect = requests.HTTPError("503")

    with pytest.raises(requests.HTTPError):
        get_weather("austin")
```

### Anti-Patterns

**1. Mocking what you own:**

```python
# BAD: Mocking your own classes means you are testing wiring, not behavior
@patch("myapp.services.UserService.create_user")
def test_register(mock_create):
    mock_create.return_value = User(id=1)
    result = register_user("test@example.com")
    assert result.id == 1
    # This test passes even if create_user is completely broken
```

**2. Over-mocking (testing the mock, not the code):**

```python
# BAD: So much mocking that the test verifies nothing real
@patch("myapp.db.session")
@patch("myapp.cache.get")
@patch("myapp.cache.set")
@patch("myapp.email.send")
@patch("myapp.metrics.increment")
def test_process_order(mock_metrics, mock_email, mock_cache_set, mock_cache_get, mock_db):
    # At this point you are testing that mock calls happen in order,
    # not that the business logic is correct.
    pass
```

**3. Asserting on mock internals:**

```python
# BAD: Fragile -- breaks if implementation changes call order
mock_db.execute.assert_called_with("INSERT INTO users ...")

# BETTER: Verify the observable outcome
user = get_user_by_email("test@example.com")
assert user is not None
```

### Better Alternative: Dependency Injection

```python
# Define a protocol/interface
from typing import Protocol

class EmailSender(Protocol):
    def send(self, to: str, subject: str, body: str) -> None: ...

# Production implementation
class SmtpEmailSender:
    def send(self, to: str, subject: str, body: str) -> None:
        # Actually send email via SMTP
        ...

# Test implementation
class FakeEmailSender:
    def __init__(self):
        self.sent: list[tuple[str, str, str]] = []

    def send(self, to: str, subject: str, body: str) -> None:
        self.sent.append((to, subject, body))

# Usage in tests
def test_registration_sends_welcome_email():
    email_sender = FakeEmailSender()
    service = UserService(email_sender=email_sender)

    service.register("user@example.com")

    assert len(email_sender.sent) == 1
    assert email_sender.sent[0][0] == "user@example.com"
    assert "Welcome" in email_sender.sent[0][1]
```

---

## Table-Driven Tests

Table-driven tests reduce duplication when testing the same function with many inputs.

### Python (pytest.mark.parametrize)

```python
import pytest

@pytest.mark.parametrize("input_str, expected", [
    ("hello world", "Hello World"),
    ("ALREADY UPPER", "Already Upper"),
    ("", ""),
    ("single", "Single"),
    ("  spaces  ", "  Spaces  "),
    ("hello-world", "Hello-World"),
])
def test_title_case(input_str, expected):
    assert title_case(input_str) == expected
```

### Go

```go
func TestParseSize(t *testing.T) {
    tests := []struct {
        name    string
        input   string
        want    int64
        wantErr bool
    }{
        {name: "bytes", input: "100B", want: 100},
        {name: "kilobytes", input: "2KB", want: 2048},
        {name: "megabytes", input: "1MB", want: 1048576},
        {name: "gigabytes", input: "1GB", want: 1073741824},
        {name: "no unit defaults to bytes", input: "500", want: 500},
        {name: "invalid input", input: "abc", wantErr: true},
        {name: "negative", input: "-1KB", wantErr: true},
        {name: "empty string", input: "", wantErr: true},
    }

    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            got, err := ParseSize(tt.input)
            if tt.wantErr {
                if err == nil {
                    t.Fatal("expected error, got nil")
                }
                return
            }
            if err != nil {
                t.Fatalf("unexpected error: %v", err)
            }
            if got != tt.want {
                t.Errorf("ParseSize(%q) = %d, want %d", tt.input, got, tt.want)
            }
        })
    }
}
```

### JavaScript / TypeScript (Jest)

```typescript
describe("formatCurrency", () => {
  const cases: [number, string, string][] = [
    [0, "USD", "$0.00"],
    [1234.5, "USD", "$1,234.50"],
    [1000, "EUR", "\u20AC1,000.00"],
    [-50, "USD", "-$50.00"],
    [0.1 + 0.2, "USD", "$0.30"],
  ];

  test.each(cases)(
    "formatCurrency(%d, %s) => %s",
    (amount, currency, expected) => {
      expect(formatCurrency(amount, currency)).toBe(expected);
    }
  );
});
```

---

## Property-Based Testing

Instead of manually choosing test inputs, let the framework generate hundreds of random inputs and verify that properties always hold.

### Python (Hypothesis)

```python
from hypothesis import given, strategies as st

@given(st.lists(st.integers()))
def test_sort_preserves_length(xs):
    assert len(sorted(xs)) == len(xs)

@given(st.lists(st.integers()))
def test_sort_is_idempotent(xs):
    assert sorted(xs) == sorted(sorted(xs))

@given(st.lists(st.integers(), min_size=1))
def test_sort_first_element_is_minimum(xs):
    assert sorted(xs)[0] == min(xs)

# More practical: test encode/decode roundtrip
@given(st.dictionaries(st.text(), st.text()))
def test_json_roundtrip(d):
    assert json.loads(json.dumps(d)) == d

# Test that a function never raises on valid input
@given(st.emails())
def test_validate_email_never_crashes(email):
    # Should return True or False, never raise
    result = validate_email(email)
    assert isinstance(result, bool)
```

### When to Use Property-Based Testing

- **Serialization/deserialization:** Verify `decode(encode(x)) == x`.
- **Sorting and searching:** Verify output properties (length, ordering, containment).
- **Parsers:** Verify they never crash on arbitrary input.
- **Mathematical functions:** Verify algebraic properties (commutativity, associativity).
- **State machines:** Verify invariants hold across random operation sequences.

### When Not to Use It

- UI rendering (properties are hard to define).
- Tests where the expected output depends on specific business rules.
- Tests that require complex setup (databases, network).

---

## Test Naming Conventions

Good test names tell you what broke without reading the test body.

### Pattern: `test_<unit>_<scenario>_<expected_result>`

```python
# Python
def test_calculate_discount_gold_tier_returns_15_percent_off():
    ...

def test_calculate_discount_negative_price_raises_value_error():
    ...

def test_user_login_invalid_password_increments_failed_attempts():
    ...
```

### Pattern: Nested describes (JavaScript)

```javascript
describe("ShoppingCart", () => {
  describe("addItem", () => {
    it("increases item count by one", () => { ... });
    it("updates the total price", () => { ... });
    it("throws when item is out of stock", () => { ... });
  });

  describe("removeItem", () => {
    it("decreases item count by one", () => { ... });
    it("removes the item when count reaches zero", () => { ... });
    it("throws when item is not in cart", () => { ... });
  });
});
```

### Pattern: Go subtests

```go
func TestShoppingCart(t *testing.T) {
    t.Run("AddItem increases count", func(t *testing.T) { ... })
    t.Run("AddItem with out-of-stock item returns error", func(t *testing.T) { ... })
    t.Run("RemoveItem decreases count", func(t *testing.T) { ... })
}
```

### Rules

- **Do not use** `test1`, `test2`, `testFoo`.
- **Do not duplicate** the function signature: `test_add_calls_add` is useless.
- **Include the scenario** (edge case, error condition, boundary value).
- **Include the expected result** when it is not obvious.

---

## CI Integration

### Basic CI Pipeline (GitHub Actions)

```yaml
name: Tests
on:
  pull_request:
  push:
    branches: [main]

jobs:
  test:
    runs-on: ubuntu-latest
    strategy:
      matrix:
        python-version: ["3.11", "3.12"]

    steps:
      - uses: actions/checkout@b4ffde65f46336ab88eb53be808477a3936bae11

      - name: Set up Python ${{ matrix.python-version }}
        uses: actions/setup-python@v5
        with:
          python-version: ${{ matrix.python-version }}

      - name: Install dependencies
        run: |
          pip install -r requirements.txt
          pip install -r requirements-dev.txt

      - name: Run linters
        run: |
          ruff check .
          mypy .

      - name: Run unit tests
        run: pytest tests/unit/ -x --tb=short -q

      - name: Run integration tests
        run: pytest tests/integration/ -x --tb=short -q

      - name: Upload coverage
        if: matrix.python-version == '3.12'
        run: |
          pytest tests/ --cov=src --cov-report=xml
          # Upload to Codecov, Coveralls, etc.
```

### CI Best Practices

- **Fail fast:** Use `-x` (stop on first failure) for faster feedback in PRs.
- **Parallelize:** Split test suites across multiple jobs or use `pytest-xdist`.
- **Cache dependencies:** Cache pip/npm/go module downloads between runs.
- **Separate stages:** Run linters before tests. No point running slow tests if formatting is wrong.
- **Flaky test policy:** Quarantine flaky tests. Never let them block the pipeline permanently, but never ignore them either. Fix within a sprint or delete.
- **Test against multiple versions:** Use matrix builds for Python, Node, Go versions you support.

### Running Tests Locally

Make it easy for developers to run the same tests CI runs:

```makefile
# Makefile
.PHONY: test test-unit test-integration lint

lint:
	ruff check .
	mypy .

test-unit:
	pytest tests/unit/ -x --tb=short -q

test-integration:
	pytest tests/integration/ -x --tb=short -q

test: lint test-unit test-integration
```

---

## Coverage Targets

### Aim for Meaningful Coverage, Not 100%

100% line coverage does not mean your code is correct. It means every line was executed at least once -- it says nothing about whether the right assertions were made.

### Recommended Targets

| Component          | Target     | Rationale                                         |
|--------------------|------------|---------------------------------------------------|
| Business logic     | 85-95%     | This is where bugs matter most                    |
| API handlers       | 70-85%     | Test happy path + main error cases                |
| Data access layer  | 60-80%     | Covered via integration tests                     |
| Generated code     | Exclude    | Auto-generated code should not count              |
| Configuration      | 0-30%      | Not worth testing directly                        |
| **Overall project** | **75-85%** | **A practical, achievable target**                |

### How to Get Useful Coverage Data

```bash
# Python: coverage with branch tracking
pytest --cov=src --cov-branch --cov-report=term-missing

# Go: coverage with function-level detail
go test -coverprofile=coverage.out ./...
go tool cover -func=coverage.out

# JavaScript: Istanbul/nyc
npx jest --coverage --coverageReporters=text-summary
```

### Coverage Anti-Patterns

**Writing tests purely to hit coverage targets:**

```python
# BAD: This "test" covers the line but asserts nothing meaningful
def test_init():
    obj = MyClass()
    assert obj is not None  # Proves the constructor does not crash. That is all.
```

**Excluding lines to inflate numbers:**

```python
# BAD: Hiding uncovered code behind pragmas
if error_condition:  # pragma: no cover
    handle_error()   # This is the code that MOST needs testing
```

### What to Do Instead

- Track coverage trends over time. It should not decrease on a PR.
- Use coverage diffs (Codecov, Coveralls) to require new code to be tested.
- Focus on branch coverage, not just line coverage. A line with an `if` statement needs both paths tested.
- Measure mutation testing occasionally to see if your tests actually catch bugs:
  ```bash
  # Python
  mutmut run --paths-to-mutate=src/

  # JavaScript
  npx stryker run
  ```
