# Security Guide

A practical security reference for application development. Every section includes concrete examples and actionable fixes.

---

## Table of Contents

1. [OWASP Top 10](#owasp-top-10)
2. [Secret Management](#secret-management)
3. [Input Validation](#input-validation)
4. [Authentication and Authorization](#authentication-and-authorization)
5. [Dependency Security](#dependency-security)
6. [Security Headers](#security-headers)
7. [Secure Logging](#secure-logging)
8. [Language-Specific Pitfalls](#language-specific-pitfalls)

---

## OWASP Top 10

### A01: Broken Access Control

**Vulnerable code -- missing authorization check:**

```python
# BAD: Any authenticated user can access any account
@app.route("/api/account/<account_id>")
@login_required
def get_account(account_id):
    return db.query(Account).get(account_id).to_json()
```

**Fixed:**

```python
# GOOD: Verify the requesting user owns the resource
@app.route("/api/account/<account_id>")
@login_required
def get_account(account_id):
    account = db.query(Account).get(account_id)
    if account.owner_id != current_user.id:
        abort(403)
    return account.to_json()
```

**Key rules:**
- Deny by default. Require explicit grants.
- Check ownership on every data-access endpoint, not just the UI.
- Use middleware or decorators to centralize authorization logic.
- Never rely on client-side hiding (hidden buttons, disabled fields) as a security control.

### A02: Cryptographic Failures

**Vulnerable code -- weak hashing:**

```python
# BAD: MD5 is broken for password storage
import hashlib
password_hash = hashlib.md5(password.encode()).hexdigest()
```

**Fixed:**

```python
# GOOD: Use bcrypt with a work factor
import bcrypt
password_hash = bcrypt.hashpw(password.encode(), bcrypt.gensalt(rounds=12))
```

**Key rules:**
- Use bcrypt, scrypt, or Argon2id for passwords. Never MD5 or SHA-family alone.
- Use AES-256-GCM or ChaCha20-Poly1305 for symmetric encryption.
- Never roll your own cryptography.
- Rotate keys on a schedule and when personnel leave.

### A03: Injection

**Vulnerable code -- SQL injection:**

```python
# BAD: String interpolation in SQL
query = f"SELECT * FROM users WHERE username = '{username}'"
cursor.execute(query)
```

**Fixed:**

```python
# GOOD: Parameterized query
cursor.execute("SELECT * FROM users WHERE username = %s", (username,))
```

**Vulnerable code -- command injection:**

```python
# BAD: Shell injection via user input
import os
os.system(f"ping -c 1 {user_input}")
```

**Fixed:**

```python
# GOOD: Use subprocess with a list (no shell)
import subprocess
subprocess.run(["ping", "-c", "1", user_input], check=True)
```

**Key rules:**
- Always use parameterized queries or an ORM.
- Never build SQL, OS commands, or LDAP queries with string concatenation.
- Use allowlists for dynamic column/table names (they cannot be parameterized).

### A04: Insecure Design

This is about architectural flaws, not implementation bugs.

**Example: No rate limiting on password reset.**

```python
# BAD: Unlimited attempts allow brute-forcing the 6-digit code
@app.route("/reset", methods=["POST"])
def reset_password():
    if request.form["code"] == stored_code:
        reset_user_password()
```

**Fixed:**

```python
# GOOD: Rate-limit and expire the code
from flask_limiter import Limiter
limiter = Limiter(app, default_limits=["5 per minute"])

@app.route("/reset", methods=["POST"])
@limiter.limit("5 per minute")
def reset_password():
    code_record = get_reset_code(request.form["email"])
    if code_record.is_expired():
        abort(410)
    if code_record.attempts >= 5:
        invalidate_code(code_record)
        abort(429)
    code_record.attempts += 1
    if request.form["code"] == code_record.code:
        reset_user_password()
```

### A05: Security Misconfiguration

**Common mistakes:**
- Debug mode enabled in production.
- Default credentials left unchanged.
- Unnecessary services or ports exposed.
- Stack traces returned to clients.
- Directory listing enabled on web servers.

**Checklist:**
- [ ] `DEBUG=False` in production.
- [ ] Default admin accounts removed or passwords changed.
- [ ] Error responses return generic messages, not stack traces.
- [ ] Unused HTTP methods disabled.
- [ ] Cloud storage buckets are private by default.

### A06: Vulnerable and Outdated Components

See [Dependency Security](#dependency-security) below.

### A07: Identification and Authentication Failures

**Vulnerable code -- session fixation:**

```python
# BAD: Session ID unchanged after login
@app.route("/login", methods=["POST"])
def login():
    if check_credentials(request.form):
        session["authenticated"] = True
```

**Fixed:**

```python
# GOOD: Regenerate session after login
@app.route("/login", methods=["POST"])
def login():
    if check_credentials(request.form):
        session.clear()
        session.regenerate()
        session["authenticated"] = True
        session["user_id"] = get_user_id(request.form["username"])
```

### A08: Software and Data Integrity Failures

- Verify checksums/signatures on downloaded artifacts.
- Pin CI/CD action versions to full commit SHAs, not tags.
- Use Subresource Integrity (SRI) for CDN scripts:

```html
<script
  src="https://cdn.example.com/lib.js"
  integrity="sha384-oqVuAfXRKap7fdgcCY5uykM6+R9GqQ8K/uxAh6rBbNE5..."
  crossorigin="anonymous"></script>
```

### A09: Security Logging and Monitoring Failures

See [Secure Logging](#secure-logging) below. Additionally:
- Alert on repeated failed logins.
- Log all access control failures.
- Ensure logs are tamper-evident (append-only, shipped to a separate system).

### A10: Server-Side Request Forgery (SSRF)

**Vulnerable code:**

```python
# BAD: User-supplied URL fetched by the server
import requests

@app.route("/fetch")
def fetch():
    url = request.args["url"]
    return requests.get(url).text
```

**Fixed:**

```python
# GOOD: Allowlist permitted domains, block internal IPs
import ipaddress, requests, urllib.parse

ALLOWED_HOSTS = {"api.example.com", "cdn.example.com"}

@app.route("/fetch")
def fetch():
    url = request.args["url"]
    parsed = urllib.parse.urlparse(url)

    if parsed.hostname not in ALLOWED_HOSTS:
        abort(403, "Host not allowed")

    # Resolve and block internal IPs
    import socket
    ip = socket.getaddrinfo(parsed.hostname, None)[0][4][0]
    if ipaddress.ip_address(ip).is_private:
        abort(403, "Internal addresses blocked")

    return requests.get(url, timeout=5).text
```

---

## Secret Management

### Never Hardcode Secrets

```python
# BAD
API_KEY = "sk-live-abc123xyz789"
DB_PASSWORD = "supersecret"

# GOOD
import os
API_KEY = os.environ["API_KEY"]
DB_PASSWORD = os.environ["DB_PASSWORD"]
```

### Environment Variables

Use `.env` files for local development only. Never commit them.

**.gitignore (required entries):**

```
.env
.env.*
*.pem
*.key
credentials.json
service-account.json
```

**Loading .env safely (Python):**

```python
from dotenv import load_dotenv
load_dotenv()  # loads .env file in development
# In production, set real env vars via your deployment platform
```

### Vault / Secrets Manager

For production, use a dedicated secrets manager:

| Platform       | Service                        |
|----------------|--------------------------------|
| AWS            | Secrets Manager, SSM Parameter Store |
| GCP            | Secret Manager                 |
| Azure          | Key Vault                      |
| Self-hosted    | HashiCorp Vault                |
| Kubernetes     | External Secrets Operator      |

**Example: AWS Secrets Manager (Python):**

```python
import boto3, json

def get_secret(name: str) -> dict:
    client = boto3.client("secretsmanager")
    response = client.get_secret_value(SecretId=name)
    return json.loads(response["SecretString"])

db_creds = get_secret("prod/db/credentials")
connection = psycopg2.connect(
    host=db_creds["host"],
    password=db_creds["password"],
)
```

### Pre-commit Hook to Block Secrets

Install `detect-secrets` or `trufflehog`:

```bash
# Install detect-secrets
pip install detect-secrets
detect-secrets scan > .secrets.baseline
# Add to pre-commit config
```

**.pre-commit-config.yaml:**

```yaml
repos:
  - repo: https://github.com/Yelp/detect-secrets
    rev: v1.4.0
    hooks:
      - id: detect-secrets
        args: ["--baseline", ".secrets.baseline"]
```

---

## Input Validation

### Principles

1. **Validate on the server.** Client-side validation is for UX, not security.
2. **Use allowlists, not denylists.** Define what is permitted, not what is forbidden.
3. **Validate type, length, format, and range.**

### Patterns

**Email validation (Python):**

```python
import re

EMAIL_REGEX = re.compile(
    r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$"
)

def validate_email(email: str) -> bool:
    if not email or len(email) > 254:
        return False
    return bool(EMAIL_REGEX.match(email))
```

**Structured validation with Pydantic:**

```python
from pydantic import BaseModel, Field, validator

class CreateUser(BaseModel):
    username: str = Field(min_length=3, max_length=30, pattern=r"^[a-zA-Z0-9_]+$")
    email: str = Field(max_length=254)
    age: int = Field(ge=13, le=150)

    @validator("email")
    def validate_email(cls, v):
        if "@" not in v:
            raise ValueError("Invalid email")
        return v.lower()
```

**Go struct tags:**

```go
type CreateUser struct {
    Username string `json:"username" validate:"required,alphanum,min=3,max=30"`
    Email    string `json:"email" validate:"required,email,max=254"`
    Age      int    `json:"age" validate:"required,gte=13,lte=150"`
}
```

### File Upload Validation

```python
ALLOWED_EXTENSIONS = {".jpg", ".jpeg", ".png", ".gif"}
MAX_FILE_SIZE = 5 * 1024 * 1024  # 5 MB

def validate_upload(file):
    # Check extension
    ext = os.path.splitext(file.filename)[1].lower()
    if ext not in ALLOWED_EXTENSIONS:
        raise ValueError(f"File type {ext} not allowed")

    # Check actual content type (not just the header)
    import magic
    mime = magic.from_buffer(file.read(2048), mime=True)
    file.seek(0)
    if mime not in {"image/jpeg", "image/png", "image/gif"}:
        raise ValueError(f"Detected MIME type {mime} not allowed")

    # Check size
    file.seek(0, os.SEEK_END)
    if file.tell() > MAX_FILE_SIZE:
        raise ValueError("File too large")
    file.seek(0)
```

---

## Authentication and Authorization

### Password Storage

Always hash passwords. Never encrypt them (encryption is reversible).

```python
# Use Argon2id -- the current recommendation from OWASP
from argon2 import PasswordHasher

ph = PasswordHasher(
    time_cost=3,
    memory_cost=65536,  # 64 MB
    parallelism=4,
)

# Store
hashed = ph.hash(password)

# Verify
try:
    ph.verify(hashed, password_attempt)
except argon2.exceptions.VerifyMismatchError:
    raise AuthenticationError("Invalid credentials")
```

### JWT Best Practices

```python
import jwt
from datetime import datetime, timedelta, timezone

# GOOD: Short-lived tokens, specific algorithm, audience check
def create_token(user_id: str) -> str:
    return jwt.encode(
        {
            "sub": user_id,
            "iat": datetime.now(timezone.utc),
            "exp": datetime.now(timezone.utc) + timedelta(minutes=15),
            "aud": "myapp",
        },
        SECRET_KEY,
        algorithm="HS256",  # Explicitly set algorithm
    )

def verify_token(token: str) -> dict:
    return jwt.decode(
        token,
        SECRET_KEY,
        algorithms=["HS256"],  # Allowlist algorithms -- never accept "none"
        audience="myapp",
    )
```

**JWT pitfalls to avoid:**
- Never accept `alg: none`.
- Never use the JWT payload without verifying the signature first.
- Keep access tokens short-lived (5-15 minutes). Use refresh tokens for longer sessions.
- Store refresh tokens server-side (database) so they can be revoked.

### Role-Based Access Control (RBAC)

```python
from functools import wraps
from enum import Enum

class Permission(Enum):
    READ_USERS = "read:users"
    WRITE_USERS = "write:users"
    DELETE_USERS = "delete:users"
    ADMIN = "admin"

ROLE_PERMISSIONS = {
    "viewer": {Permission.READ_USERS},
    "editor": {Permission.READ_USERS, Permission.WRITE_USERS},
    "admin": {Permission.READ_USERS, Permission.WRITE_USERS,
              Permission.DELETE_USERS, Permission.ADMIN},
}

def require_permission(permission: Permission):
    def decorator(f):
        @wraps(f)
        def wrapper(*args, **kwargs):
            user_role = get_current_user_role()
            if permission not in ROLE_PERMISSIONS.get(user_role, set()):
                abort(403)
            return f(*args, **kwargs)
        return wrapper
    return decorator

@app.route("/api/users/<user_id>", methods=["DELETE"])
@login_required
@require_permission(Permission.DELETE_USERS)
def delete_user(user_id):
    # ...
```

### Multi-Factor Authentication

- Offer TOTP (Google Authenticator, Authy) as a baseline.
- Prefer WebAuthn/FIDO2 hardware keys for high-security accounts.
- SMS-based 2FA is better than nothing but vulnerable to SIM-swapping.
- Store backup codes hashed, just like passwords.

---

## Dependency Security

### Lock Files

Always commit lock files. They pin exact versions and integrity hashes.

| Ecosystem | Lock File              | Install Command         |
|-----------|------------------------|-------------------------|
| Node.js   | `package-lock.json`    | `npm ci`                |
| Python    | `requirements.txt` (pinned) or `poetry.lock` | `pip install -r requirements.txt` |
| Go        | `go.sum`               | `go mod verify`         |
| Rust      | `Cargo.lock`           | `cargo build --locked`  |
| Ruby      | `Gemfile.lock`         | `bundle install --frozen` |

### Auditing

Run audits in CI on every pull request:

```bash
# Node.js
npm audit --audit-level=high

# Python
pip-audit

# Go
govulncheck ./...

# Rust
cargo audit

# Ruby
bundle-audit check --update
```

### Supply Chain Protections

- **Pin GitHub Actions to SHA, not tags:**
  ```yaml
  # BAD
  uses: actions/checkout@v4
  # GOOD
  uses: actions/checkout@b4ffde65f46336ab88eb53be808477a3936bae11 # v4.1.1
  ```
- **Use a private registry mirror** to avoid typosquatting.
- **Review new dependencies** before adding them. Check maintainer count, download trends, and known advisories.
- **Enable Dependabot or Renovate** for automated update PRs.

---

## Security Headers

Set these headers on all HTTP responses from your web application:

```nginx
# Nginx example
add_header Content-Security-Policy "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'self'; form-action 'self';" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-Frame-Options "DENY" always;
add_header Referrer-Policy "strict-origin-when-cross-origin" always;
add_header Permissions-Policy "camera=(), microphone=(), geolocation=()" always;
add_header Strict-Transport-Security "max-age=63072000; includeSubDomains; preload" always;
```

**Express.js with Helmet:**

```javascript
const helmet = require("helmet");

app.use(
  helmet({
    contentSecurityPolicy: {
      directives: {
        defaultSrc: ["'self'"],
        scriptSrc: ["'self'"],
        styleSrc: ["'self'", "'unsafe-inline'"],
        imgSrc: ["'self'", "data:"],
        connectSrc: ["'self'"],
        frameAncestors: ["'none'"],
      },
    },
    hsts: { maxAge: 63072000, includeSubDomains: true, preload: true },
  })
);
```

### Header Reference

| Header                    | Purpose                                    | Recommended Value                |
|---------------------------|--------------------------------------------|----------------------------------|
| `Content-Security-Policy` | Prevents XSS by controlling resource loading | `default-src 'self'` as a baseline |
| `Strict-Transport-Security` | Forces HTTPS                             | `max-age=63072000; includeSubDomains` |
| `X-Content-Type-Options`  | Prevents MIME sniffing                     | `nosniff`                        |
| `X-Frame-Options`         | Prevents clickjacking                      | `DENY`                           |
| `Referrer-Policy`         | Controls referrer information leakage      | `strict-origin-when-cross-origin` |
| `Permissions-Policy`      | Restricts browser features                 | Disable unused features          |

---

## Secure Logging

### Never Log Secrets

```python
# BAD
logger.info(f"Connecting to DB with password={db_password}")
logger.debug(f"API response: {response.text}")  # May contain tokens
logger.info(f"User login: {user.email}, token={user.session_token}")

# GOOD
logger.info("Connecting to DB as user=%s host=%s", db_user, db_host)
logger.debug("API response status=%d content_length=%d", response.status_code, len(response.text))
logger.info("User login: user_id=%s", user.id)
```

### PII Handling

```python
import re

def redact_pii(message: str) -> str:
    """Redact common PII patterns from log messages."""
    # Email addresses
    message = re.sub(
        r"[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}",
        "[REDACTED_EMAIL]",
        message,
    )
    # Credit card numbers (basic pattern)
    message = re.sub(r"\b\d{4}[-\s]?\d{4}[-\s]?\d{4}[-\s]?\d{4}\b", "[REDACTED_CC]", message)
    # SSN
    message = re.sub(r"\b\d{3}-\d{2}-\d{4}\b", "[REDACTED_SSN]", message)
    # Bearer tokens
    message = re.sub(r"Bearer\s+[A-Za-z0-9\-._~+/]+=*", "Bearer [REDACTED]", message)
    return message


class RedactingFormatter(logging.Formatter):
    def format(self, record):
        original = super().format(record)
        return redact_pii(original)
```

### What to Log

| Event                        | Log Level | Required Fields                          |
|------------------------------|-----------|------------------------------------------|
| Successful authentication    | INFO      | user_id, IP, timestamp                   |
| Failed authentication        | WARN      | attempted_username, IP, timestamp        |
| Authorization failure        | WARN      | user_id, resource, action, IP            |
| Input validation failure     | WARN      | endpoint, field, IP                      |
| System error                 | ERROR     | error_type, stack trace, request_id      |
| Admin action                 | INFO      | admin_id, action, target, timestamp      |

### What to Never Log

- Passwords or password hashes
- API keys, tokens, secrets
- Credit card numbers
- Social Security Numbers
- Full session IDs (log last 4 characters at most)
- Raw request bodies that may contain PII

---

## Language-Specific Pitfalls

### Python

**`eval` and `exec` -- code injection:**

```python
# BAD: Arbitrary code execution
user_expr = request.args["expr"]
result = eval(user_expr)  # User sends: __import__('os').system('rm -rf /')

# GOOD: Use ast.literal_eval for safe literal parsing
import ast
result = ast.literal_eval(user_expr)  # Only allows strings, numbers, tuples, lists, dicts, booleans, None

# GOOD: For math expressions, use a purpose-built parser
# pip install simpleeval
from simpleeval import simple_eval
result = simple_eval(user_expr)
```

**Pickle deserialization:**

```python
# BAD: pickle.loads executes arbitrary code
import pickle
data = pickle.loads(untrusted_bytes)

# GOOD: Use JSON or a safe serialization format
import json
data = json.loads(untrusted_string)
```

**YAML loading:**

```python
# BAD: yaml.load can execute arbitrary Python
import yaml
data = yaml.load(untrusted_string)

# GOOD: Use safe_load
data = yaml.safe_load(untrusted_string)
```

### JavaScript / TypeScript

**Prototype pollution:**

```javascript
// BAD: Recursive merge without checking keys
function merge(target, source) {
  for (const key in source) {
    if (typeof source[key] === "object") {
      target[key] = target[key] || {};
      merge(target[key], source[key]);
    } else {
      target[key] = source[key];
    }
  }
}
// Attacker sends: {"__proto__": {"isAdmin": true}}
// Now ALL objects have isAdmin === true

// GOOD: Block dangerous keys
function safeMerge(target, source) {
  for (const key of Object.keys(source)) {
    if (key === "__proto__" || key === "constructor" || key === "prototype") {
      continue;
    }
    if (
      typeof source[key] === "object" &&
      source[key] !== null &&
      !Array.isArray(source[key])
    ) {
      target[key] = target[key] || {};
      safeMerge(target[key], source[key]);
    } else {
      target[key] = source[key];
    }
  }
  return target;
}

// BEST: Use Object.create(null) for lookup maps or use Map
const lookup = Object.create(null); // No prototype chain
```

**`innerHTML` XSS:**

```javascript
// BAD
element.innerHTML = userInput;

// GOOD: Use textContent for plain text
element.textContent = userInput;

// GOOD: Use a sanitizer for rich content
import DOMPurify from "dompurify";
element.innerHTML = DOMPurify.sanitize(userInput);
```

### Go

**Race conditions:**

```go
// BAD: Unsynchronized map access
var cache = make(map[string]string)

func handler(w http.ResponseWriter, r *http.Request) {
    // Multiple goroutines read/write concurrently -- panic or corruption
    cache[r.URL.Path] = r.FormValue("data")
    fmt.Fprint(w, cache[r.URL.Path])
}

// GOOD: Use sync.RWMutex or sync.Map
var (
    cache   = make(map[string]string)
    cacheMu sync.RWMutex
)

func handler(w http.ResponseWriter, r *http.Request) {
    cacheMu.Lock()
    cache[r.URL.Path] = r.FormValue("data")
    cacheMu.Unlock()

    cacheMu.RLock()
    val := cache[r.URL.Path]
    cacheMu.RUnlock()

    fmt.Fprint(w, val)
}
```

**Integer overflow in length checks:**

```go
// BAD: len() returns int, which can overflow on 32-bit systems
if len(data) + headerSize > maxSize {
    return errors.New("too large")
}

// GOOD: Subtract to avoid overflow
if len(data) > maxSize - headerSize {
    return errors.New("too large")
}
```

Always run `go vet` and `staticcheck` in CI. Use the `-race` flag during testing:

```bash
go test -race ./...
```

### Rust

**`unsafe` blocks:**

```rust
// BAD: Unnecessary unsafe for performance micro-optimization
unsafe {
    let val = *ptr; // Can cause undefined behavior if ptr is dangling
}

// GOOD: Use safe abstractions
// Only use unsafe when:
// 1. You have a clear safety invariant documented
// 2. There is no safe alternative
// 3. The unsafe block is as small as possible

/// # Safety
/// `ptr` must be valid and properly aligned, and the data must not be
/// concurrently modified.
unsafe fn read_value(ptr: *const u32) -> u32 {
    *ptr
}
```

**Rules for `unsafe` Rust:**
- Minimize the size of `unsafe` blocks.
- Document the safety invariant with a `# Safety` doc comment.
- Wrap unsafe operations in safe abstractions with checked preconditions.
- Use `miri` in CI to detect undefined behavior:
  ```bash
  cargo +nightly miri test
  ```
- Prefer crates like `zerocopy` or `bytemuck` over raw pointer casts.

---

## Quick Reference Checklist

- [ ] All secrets loaded from environment or a secrets manager.
- [ ] `.gitignore` blocks `.env`, keys, and credential files.
- [ ] Pre-commit hook scans for leaked secrets.
- [ ] All SQL uses parameterized queries.
- [ ] All user input validated on the server with allowlists.
- [ ] Passwords hashed with Argon2id or bcrypt.
- [ ] JWTs have short expiry and algorithm allowlists.
- [ ] Dependencies pinned in lock files and audited in CI.
- [ ] Security headers set on all responses.
- [ ] Logs never contain secrets or unredacted PII.
- [ ] No use of `eval`, `pickle.loads`, or `yaml.load` on untrusted input.
- [ ] Go tests run with `-race`. Rust minimizes `unsafe`.
