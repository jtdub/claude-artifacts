# Skill: Security Audit

## Trigger

Use when the user asks to audit, review, or check a codebase for security issues. Also trigger on:
- "check for vulnerabilities"
- "security review"
- "find security issues"
- "is this code secure?"

## Instructions

Perform a systematic security audit of the codebase. Follow these steps in order:

### Step 1: Identify the Tech Stack

- Detect languages, frameworks, and dependency managers
- Check for configuration files (Dockerfile, CI configs, env files)
- Note the application type (web API, CLI tool, library, etc.)

### Step 2: Check for Hardcoded Secrets

Search for patterns indicating hardcoded credentials:

```
# Patterns to search for
- API keys: /[A-Za-z0-9_]{20,}/ in string assignments
- AWS keys: /AKIA[0-9A-Z]{16}/
- Private keys: /-----BEGIN (RSA |EC |DSA )?PRIVATE KEY-----/
- Connection strings: /postgresql:\/\/|mysql:\/\/|mongodb:\/\//
- JWT secrets: /secret.*=.*["'][^"']{8,}["']/i
- Password assignments: /password\s*=\s*["'][^"']+["']/i
- Token assignments: /token\s*=\s*["'][^"']+["']/i
```

Check that `.gitignore` excludes: `.env`, `*.pem`, `*.key`, `credentials.*`

### Step 3: Injection Vulnerabilities

#### SQL Injection
- Search for string concatenation/interpolation in SQL queries
- Verify parameterized queries are used consistently
- Check ORM usage for raw query escapes

#### Command Injection
- Search for shell execution with user input (`subprocess`, `exec`, `os.system`, `child_process`)
- Verify arguments are passed as arrays, not strings

#### XSS (Cross-Site Scripting)
- Search for unescaped output in templates
- Check for `innerHTML`, `dangerouslySetInnerHTML`, `v-html`, `|safe`
- Verify Content-Security-Policy headers

#### Path Traversal
- Search for file operations using user-controlled paths
- Check for `../` sanitization
- Verify paths are resolved and validated against an allowed base directory

#### SSRF (Server-Side Request Forgery)
- Search for HTTP requests using user-controlled URLs
- Check for URL validation and allowlisting

### Step 4: Input Validation

- Check API endpoints for input validation (schemas, types, bounds)
- Verify file upload restrictions (type, size, name sanitization)
- Check for deserialization of untrusted data (`pickle`, `yaml.load`, `JSON.parse` of user input into trusted objects)

### Step 5: Authentication & Authorization

- Check for authentication on all sensitive endpoints
- Verify authorization checks (not just authentication)
- Look for IDOR vulnerabilities (direct object reference without ownership check)
- Check session management (secure flags, expiration, rotation)
- Verify password hashing uses bcrypt/argon2/scrypt (not MD5/SHA)

### Step 6: Dependency Vulnerabilities

Run the appropriate audit tool:
- **Python**: `pip-audit` or `safety check`
- **Node.js**: `npm audit` or `pnpm audit`
- **Go**: `govulncheck ./...`
- **Rust**: `cargo audit`

### Step 7: Configuration Security

- Check for debug mode enabled in production configs
- Verify HTTPS/TLS configuration
- Check CORS policy (not `*` in production)
- Verify security headers (CSP, HSTS, X-Frame-Options, X-Content-Type-Options)
- Check for exposed debug endpoints, stack traces, or verbose error messages

### Language-Specific Checks

#### Python
- `eval()`, `exec()`, `__import__()` with user input
- `pickle.loads()` on untrusted data
- `yaml.load()` without `Loader=SafeLoader`
- `subprocess` with `shell=True`
- `os.system()` calls
- `tempfile` usage without proper cleanup

#### JavaScript/TypeScript
- `eval()`, `Function()`, `setTimeout(string)`
- `innerHTML`, `document.write()`
- `child_process.exec()` with string interpolation
- Prototype pollution via `Object.assign` or spread with user input
- Missing `helmet` or security headers in Express/Fastify
- RegExp DoS (ReDoS) with user-controlled patterns

#### Go
- `unsafe` package usage
- `text/template` instead of `html/template` for HTML
- Missing `context.Context` timeouts on HTTP clients
- Unbounded `goroutine` creation from user input
- Missing input validation in HTTP handlers

#### Rust
- `unsafe` blocks without `// SAFETY:` documentation
- `.unwrap()` on user-influenced data
- `std::process::Command` with shell interpolation
- Missing bounds checks on slice indexing

## Output Format

Report findings in this structure:

```markdown
## Security Audit Report

### Summary
- **Critical**: X findings
- **High**: X findings
- **Medium**: X findings
- **Low**: X findings
- **Info**: X findings

### Findings

#### [CRITICAL] Finding Title
- **File**: `path/to/file.py:42`
- **Category**: SQL Injection
- **Description**: User input is interpolated directly into SQL query
- **Evidence**: `db.execute(f"SELECT * FROM users WHERE id = {user_id}")`
- **Remediation**: Use parameterized queries: `db.execute("SELECT * FROM users WHERE id = %s", (user_id,))`

...
```

### Severity Levels

| Level | Definition |
|-------|-----------|
| **Critical** | Directly exploitable, leads to data breach or RCE |
| **High** | Exploitable with some conditions, significant impact |
| **Medium** | Requires specific conditions, moderate impact |
| **Low** | Minor issue, limited exploitability or impact |
| **Info** | Best practice recommendation, no direct vulnerability |
