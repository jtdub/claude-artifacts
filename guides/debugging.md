# Debugging Playbook

A systematic reference for diagnosing and fixing bugs efficiently.

---

## Table of Contents

1. [Systematic Debugging Methodology](#systematic-debugging-methodology)
2. [Common Bug Patterns](#common-bug-patterns)
3. [Language-Specific Debugging Tools](#language-specific-debugging-tools)
4. [Log Analysis Techniques](#log-analysis-techniques)
5. [Performance Profiling Basics](#performance-profiling-basics)
6. [Network Debugging](#network-debugging)
7. [Git Bisect for Regression Hunting](#git-bisect-for-regression-hunting)

---

## Systematic Debugging Methodology

Do not guess. Follow a process.

### Step 1: Reproduce the Bug

Before fixing anything, create a reliable reproduction case.

- **Get the exact steps.** "It doesn't work" is not a bug report. Get: input, environment, steps, expected result, actual result.
- **Reproduce locally.** If you cannot reproduce it, you cannot verify a fix.
- **Minimize the reproduction.** Strip away everything unrelated until you have the smallest case that triggers the bug.

```bash
# Capture the environment
python --version
pip freeze | grep relevant-package
env | grep -i relevant_var
uname -a
```

### Step 2: Gather Evidence

Do not jump to conclusions. Collect data first.

- Read the error message carefully. The answer is often in the stack trace.
- Check logs at the exact timestamp of the failure.
- Look at recent changes: `git log --oneline --since="3 days ago" -- path/to/module`
- Check monitoring dashboards for anomalies around the failure time.

### Step 3: Form a Hypothesis

Based on evidence, propose a specific, testable explanation:

- "The null pointer exception on line 42 occurs because `user.address` is None when the user has not completed onboarding."
- Not: "Something is wrong with the user object."

### Step 4: Test the Hypothesis

Change one variable at a time.

```python
# Add a targeted assertion to test your hypothesis
def process_order(user, items):
    assert user.address is not None, f"User {user.id} has no address (onboarded={user.onboarded})"
    # ... rest of function
```

If the hypothesis is confirmed, fix it. If not, return to Step 2 with new data.

### Step 5: Fix and Verify

- Write a test that reproduces the bug before fixing it.
- Apply the minimal fix.
- Run the reproduction test -- it should pass now.
- Run the full test suite -- make sure nothing else broke.

### Step 6: Prevent Recurrence

- Could this class of bug happen elsewhere? Search for similar patterns.
- Add validation, type checks, or linting rules to catch it automatically.
- Update documentation if the failure mode was non-obvious.

---

## Common Bug Patterns

### Off-by-One Errors

The most frequent bug in computing.

```python
# BUG: Skips the last element
for i in range(len(items) - 1):
    process(items[i])

# FIX:
for i in range(len(items)):
    process(items[i])

# BETTER: Avoid index arithmetic entirely
for item in items:
    process(item)
```

```python
# BUG: Fence-post error in pagination
# Page 1 returns items 0-9, page 2 returns items 10-19
# But offset calculation skips item 10 or duplicates item 9
offset = page * page_size  # If page is 1-based, this is wrong

# FIX:
offset = (page - 1) * page_size  # 1-based pages
```

**Prevention:** Use inclusive-start, exclusive-end ranges consistently (like Python slices). Prefer iterators over manual indexing. Always test boundaries: empty input, single element, first page, last page.

### Race Conditions

Multiple threads or processes access shared state without synchronization.

**Symptoms:**
- Bug appears intermittently.
- Bug appears under load but not in dev.
- Bug disappears when you add logging (timing changes).
- Test passes individually but fails when run with other tests.

```python
# BUG: Check-then-act race condition
if not os.path.exists(filepath):
    # Another process creates the file here
    with open(filepath, "w") as f:
        f.write(data)

# FIX: Use atomic operations
import tempfile
# Write to temp file, then atomically rename
fd, tmp_path = tempfile.mkstemp(dir=os.path.dirname(filepath))
try:
    with os.fdopen(fd, "w") as f:
        f.write(data)
    os.rename(tmp_path, filepath)  # Atomic on POSIX
except:
    os.unlink(tmp_path)
    raise
```

```python
# BUG: Race in "get or create" without a lock
user = db.query(User).filter_by(email=email).first()
if user is None:
    user = User(email=email)  # Two threads both see None, both insert
    db.add(user)
    db.commit()  # IntegrityError (if you are lucky)

# FIX: Use database-level uniqueness + retry
from sqlalchemy.exc import IntegrityError

try:
    user = User(email=email)
    db.add(user)
    db.commit()
except IntegrityError:
    db.rollback()
    user = db.query(User).filter_by(email=email).first()
```

### Null / None / Nil Reference Errors

```python
# BUG: Assumes the key exists
config = load_config()
db_host = config["database"]["host"]  # KeyError if "database" is missing

# FIX: Use .get() with defaults or validate the config structure upfront
db_host = config.get("database", {}).get("host", "localhost")

# BETTER: Validate config at startup with a schema
from pydantic import BaseModel

class DatabaseConfig(BaseModel):
    host: str = "localhost"
    port: int = 5432

class AppConfig(BaseModel):
    database: DatabaseConfig = DatabaseConfig()

config = AppConfig(**load_config())
```

```go
// BUG: Not checking error before using result
result, err := doSomething()
fmt.Println(result.Value) // panic if err != nil and result is nil

// FIX: Always check error first
result, err := doSomething()
if err != nil {
    return fmt.Errorf("doSomething failed: %w", err)
}
fmt.Println(result.Value)
```

### Memory Leaks

**Common causes:**
- Event listeners never removed.
- Goroutines or threads never terminated.
- Caches that grow without bounds.
- Circular references preventing garbage collection (in languages with reference counting).

```javascript
// BUG: Event listener leak -- new listener added on every render
function MyComponent() {
  useEffect(() => {
    window.addEventListener("resize", handleResize);
    // Missing cleanup
  });
}

// FIX: Return a cleanup function
function MyComponent() {
  useEffect(() => {
    window.addEventListener("resize", handleResize);
    return () => window.removeEventListener("resize", handleResize);
  }, []);
}
```

```go
// BUG: Goroutine leak -- no way to stop it
func startWorker() {
    go func() {
        for {
            processItem() // Runs forever, even after parent is done
        }
    }()
}

// FIX: Use context for cancellation
func startWorker(ctx context.Context) {
    go func() {
        for {
            select {
            case <-ctx.Done():
                return
            default:
                processItem()
            }
        }
    }()
}
```

```python
# BUG: Unbounded cache
cache = {}

def get_data(key):
    if key not in cache:
        cache[key] = expensive_fetch(key)  # Grows forever
    return cache[key]

# FIX: Use an LRU cache with a max size
from functools import lru_cache

@lru_cache(maxsize=1024)
def get_data(key):
    return expensive_fetch(key)
```

---

## Language-Specific Debugging Tools

### Python

```bash
# Built-in debugger
python -m pdb script.py

# Better: ipdb (install with pip install ipdb)
# Add a breakpoint anywhere in your code:
```

```python
# Drop into debugger at this line
breakpoint()  # Python 3.7+. Uses PYTHONBREAKPOINT env var.

# Common pdb commands:
# n          -- next line
# s          -- step into function
# c          -- continue to next breakpoint
# p expr     -- print expression
# pp expr    -- pretty-print expression
# l          -- list source around current line
# w          -- show call stack
# up / down  -- move up/down the call stack
# b 42       -- set breakpoint at line 42
# b func     -- set breakpoint at function
```

```bash
# Memory profiling
pip install memory-profiler
python -m memory_profiler script.py

# CPU profiling
python -m cProfile -s cumtime script.py

# Trace all function calls
python -m trace --trace script.py
```

### JavaScript / TypeScript

```javascript
// Browser DevTools
debugger; // Pauses execution when DevTools is open

// Node.js debugging
// Start with: node --inspect script.js
// Then open chrome://inspect in Chrome

// Console methods people forget about:
console.table(arrayOfObjects);     // Display as table
console.time("label");             // Start timer
// ...code...
console.timeEnd("label");          // Print elapsed time
console.trace("Reached here");     // Print stack trace
console.count("loop iteration");   // Count calls
```

```bash
# Node.js memory debugging
node --inspect --max-old-space-size=512 script.js
# Take heap snapshots in Chrome DevTools -> Memory tab

# Clinic.js -- automated Node.js profiling
npx clinic doctor -- node server.js
npx clinic flame -- node server.js
```

### Go

```bash
# Delve debugger
dlv debug ./cmd/server

# Common Delve commands:
# break main.go:42   -- set breakpoint
# continue            -- run to next breakpoint
# next                -- step over
# step                -- step into
# print varname       -- print variable
# goroutines          -- list all goroutines
# goroutine 5         -- switch to goroutine 5
# stack               -- show stack trace

# Race detector (invaluable)
go run -race ./cmd/server
go test -race ./...

# CPU and memory profiling via pprof
import _ "net/http/pprof"
# Then: go tool pprof http://localhost:6060/debug/pprof/heap
# Interactive commands: top, list functionName, web (opens browser)
```

### Rust

```bash
# GDB or LLDB
rust-gdb target/debug/myprogram
rust-lldb target/debug/myprogram

# Logging with RUST_LOG
RUST_LOG=debug cargo run
RUST_LOG=myapp::module=trace cargo run

# Backtrace on panic
RUST_BACKTRACE=1 cargo run
RUST_BACKTRACE=full cargo run  # With all frames

# Detect undefined behavior (nightly only)
cargo +nightly miri test

# Memory leak detection
# Compile with: cargo build, then run under valgrind
valgrind --leak-check=full target/debug/myprogram
```

### Shell / Bash

```bash
# Trace every command as it executes
bash -x script.sh

# Or add to the script:
set -x    # Enable trace
set +x    # Disable trace

# Strict mode -- catch errors early
set -euo pipefail
# -e: Exit on error
# -u: Error on unset variables
# -o pipefail: Pipe fails if any command fails
```

---

## Log Analysis Techniques

### Filtering and Searching

```bash
# Find errors in the last 5 minutes of logs
# (adjust format to match your log timestamps)
grep -E "ERROR|CRITICAL" app.log | tail -100

# JSON logs -- use jq
cat app.log | jq 'select(.level == "error") | {time: .timestamp, msg: .message, err: .error}'

# Filter by time range (JSON logs with ISO timestamps)
cat app.log | jq 'select(.timestamp >= "2026-03-07T10:00:00" and .timestamp <= "2026-03-07T11:00:00")'

# Count errors by type
cat app.log | jq -r 'select(.level == "error") | .error_type' | sort | uniq -c | sort -rn

# Follow logs in real time with filtering
tail -f app.log | grep --line-buffered "user_id=12345"
```

### Correlating Across Services

Use request IDs to trace a request across microservices:

```bash
# Find a request ID from the API gateway log
grep "req_abc123" gateway.log

# Then search all service logs for that ID
grep -r "req_abc123" /var/log/services/

# With structured logging and a log aggregator (ELK, Loki, Datadog):
# Search: request_id:"req_abc123"
# Sort by timestamp to see the full request flow
```

### Common Log Patterns to Search For

| Pattern                    | What It Reveals                              |
|----------------------------|----------------------------------------------|
| `timeout`                  | Network or database latency issues           |
| `connection refused`       | Service down or wrong port                   |
| `out of memory`            | Memory leak or undersized instance           |
| `deadlock`                 | Concurrent access bug                        |
| `retry` + increasing count | Transient failure becoming persistent        |
| `slow query`               | Database performance issue                   |
| Sudden drop in log volume  | Service crashed or logging broke             |

---

## Performance Profiling Basics

### Step 1: Measure Before Optimizing

Never optimize based on intuition. Profile first to find the actual bottleneck.

```python
# Quick timing in Python
import time

start = time.perf_counter()
result = do_work()
elapsed = time.perf_counter() - start
print(f"do_work took {elapsed:.3f}s")
```

```python
# cProfile for CPU profiling
import cProfile
import pstats

with cProfile.Profile() as pr:
    do_work()

stats = pstats.Stats(pr)
stats.sort_stats("cumulative")
stats.print_stats(20)  # Top 20 functions by cumulative time
```

### Step 2: Identify the Bottleneck Type

| Symptom                  | Likely Bottleneck     | Tool                        |
|--------------------------|-----------------------|-----------------------------|
| CPU at 100%              | CPU-bound computation | cProfile, perf, pprof       |
| CPU low, response slow   | I/O-bound (DB, net)  | Async profiler, tracing     |
| Memory growing over time | Memory leak           | memory_profiler, heap dumps |
| Throughput plateaus       | Contention/locking    | Lock profiling, thread dumps|

### Step 3: Common Quick Wins

**Database queries:**

```sql
-- Find slow queries (PostgreSQL)
SELECT query, mean_exec_time, calls
FROM pg_stat_statements
ORDER BY mean_exec_time DESC
LIMIT 10;

-- Check if an index is being used
EXPLAIN ANALYZE SELECT * FROM users WHERE email = 'test@example.com';
-- Look for "Seq Scan" -- that means no index is being used
```

**N+1 query problem:**

```python
# BAD: 1 query for orders + N queries for users
orders = db.query(Order).all()
for order in orders:
    print(order.user.name)  # Each access triggers a separate query

# FIX: Eager load the relationship
orders = db.query(Order).options(joinedload(Order.user)).all()
for order in orders:
    print(order.user.name)  # No additional queries
```

**Caching repeated computations:**

```python
# Before: called 1000 times with ~50 unique inputs
def get_user_permissions(user_id: int) -> set:
    return db.query(Permission).filter_by(user_id=user_id).all()

# After: cache with TTL
from cachetools import TTLCache

_permission_cache = TTLCache(maxsize=256, ttl=60)

def get_user_permissions(user_id: int) -> set:
    if user_id not in _permission_cache:
        _permission_cache[user_id] = db.query(Permission).filter_by(user_id=user_id).all()
    return _permission_cache[user_id]
```

---

## Network Debugging

### curl for HTTP Debugging

```bash
# Verbose output -- see headers, TLS handshake, timing
curl -v https://api.example.com/health

# Show only response headers
curl -I https://api.example.com/health

# POST with JSON body
curl -X POST https://api.example.com/users \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"email": "test@example.com"}'

# Timing breakdown
curl -o /dev/null -s -w "\
  DNS:        %{time_namelookup}s\n\
  Connect:    %{time_connect}s\n\
  TLS:        %{time_appconnect}s\n\
  TTFB:       %{time_starttransfer}s\n\
  Total:      %{time_total}s\n\
  HTTP Code:  %{http_code}\n" \
  https://api.example.com/health

# Follow redirects
curl -L https://example.com

# Ignore TLS errors (dev only, never in production scripts)
curl -k https://self-signed.example.com
```

### DNS Debugging

```bash
# Check DNS resolution
dig api.example.com
nslookup api.example.com

# Check from a specific DNS server
dig @8.8.8.8 api.example.com

# Check DNS propagation for a new record
dig +short api.example.com @8.8.8.8
dig +short api.example.com @1.1.1.1

# Reverse DNS
dig -x 93.184.216.34
```

### TCP/Port Debugging

```bash
# Check if a port is open
nc -zv hostname 5432

# Check what is listening on a port (Linux)
ss -tlnp | grep 5432

# Check what is listening on a port (macOS)
lsof -i :5432

# Test TCP connection with timeout
nc -zv -w 3 hostname 5432

# Trace the network path
traceroute api.example.com
# or with TCP instead of ICMP (more reliable through firewalls)
traceroute -T -p 443 api.example.com
```

### Common Network Issues

| Symptom                          | Likely Cause                        | Diagnostic                          |
|----------------------------------|-------------------------------------|-------------------------------------|
| Connection refused               | Service not running or wrong port   | `ss -tlnp`, check service status    |
| Connection timed out             | Firewall blocking, host unreachable | `traceroute`, check security groups |
| DNS resolution failed            | DNS misconfiguration                | `dig`, check `/etc/resolv.conf`     |
| TLS handshake failure            | Certificate expired or mismatched   | `curl -v`, `openssl s_client`       |
| Intermittent timeouts            | Network congestion, DNS rotation    | `mtr`, check for packet loss        |
| 502 Bad Gateway                  | Backend crashed or not ready        | Check backend logs and health       |

### TLS / Certificate Debugging

```bash
# Check certificate details
openssl s_client -connect api.example.com:443 < /dev/null 2>/dev/null | openssl x509 -noout -dates -subject -issuer

# Check certificate chain
openssl s_client -connect api.example.com:443 -showcerts < /dev/null

# Check if certificate matches the hostname
openssl s_client -connect api.example.com:443 -servername api.example.com < /dev/null
```

---

## Git Bisect for Regression Hunting

When something worked before and now it does not, `git bisect` finds the exact commit that introduced the regression using binary search.

### Manual Bisect

```bash
# Start bisecting
git bisect start

# Mark the current (broken) commit as bad
git bisect bad

# Mark a known-good commit (e.g., last week's release tag)
git bisect good v2.3.0

# Git checks out a commit in the middle. Test it.
# If it works:
git bisect good

# If it is broken:
git bisect bad

# Repeat until git identifies the first bad commit.
# Typically takes log2(N) steps. 1000 commits = ~10 steps.

# When done, reset to your original branch:
git bisect reset
```

### Automated Bisect

Write a script that returns exit code 0 for "good" and non-zero for "bad":

```bash
# Automated: run a test to check each commit
git bisect start
git bisect bad HEAD
git bisect good v2.3.0
git bisect run pytest tests/test_billing.py::test_calculate_tax -x

# Git will automatically binary-search and report the first bad commit.
```

```bash
# Automated with a custom script
git bisect start HEAD v2.3.0
git bisect run bash -c '
  make build 2>/dev/null && \
  ./run_specific_test.sh
'
```

### Tips

- **Use a specific, fast test.** The script runs at every bisect step. A 1-second test on 1000 commits finishes in ~10 seconds total.
- **Skip commits that do not build:** If a commit fails to compile, tell git to skip it:
  ```bash
  git bisect skip
  ```
- **Bisect on a detached HEAD is fine.** Git manages the state.
- **Save your bisect log** for documentation:
  ```bash
  git bisect log > bisect.log
  ```
- **Replay a bisect:**
  ```bash
  git bisect replay bisect.log
  ```

### Example: Full Workflow

```bash
# 1. You know the bug was not present in v2.3.0 (released 2 weeks ago)
git bisect start
git bisect bad HEAD
git bisect good v2.3.0

# 2. Git says: "Bisecting: 47 revisions left to test after this (roughly 6 steps)"
# It checks out a middle commit.

# 3. Run your test
python -c "from myapp.billing import calculate_tax; assert calculate_tax(100) == 8.25"

# 4. It passes, so:
git bisect good

# 5. Git checks out another commit. Repeat steps 3-4.
# After ~6 iterations:
# "abc1234 is the first bad commit"
# commit abc1234
# Author: someone
# Date: Thu Mar 5 14:22:00 2026
#     Refactor tax calculation to use new rate table

# 6. Now you know exactly which commit broke it. Examine the diff:
git show abc1234

# 7. Clean up
git bisect reset
```
