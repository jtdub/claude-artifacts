# Skill: Dependency Check

## Trigger

Use when the user asks to audit, check, or review project dependencies. Also trigger on:
- "check for vulnerable dependencies"
- "are my dependencies up to date"
- "audit packages"
- "dependency security"

## Instructions

### Step 1: Detect Package Manager

Identify the dependency manager by checking for:

| File | Ecosystem |
|------|-----------|
| `pyproject.toml`, `requirements.txt`, `Pipfile` | Python |
| `package.json`, `package-lock.json`, `pnpm-lock.yaml` | Node.js |
| `go.mod`, `go.sum` | Go |
| `Cargo.toml`, `Cargo.lock` | Rust |
| `Gemfile`, `Gemfile.lock` | Ruby |
| `pom.xml`, `build.gradle` | Java/Kotlin |

### Step 2: Vulnerability Scan

Run the appropriate audit tool:

#### Python
```bash
# Install if needed: pip install pip-audit
pip-audit
# Or with safety:
safety check
```

#### Node.js
```bash
npm audit
# Or with pnpm:
pnpm audit
```

#### Go
```bash
# Install if needed: go install golang.org/x/vuln/cmd/govulncheck@latest
govulncheck ./...
```

#### Rust
```bash
# Install if needed: cargo install cargo-audit
cargo audit
```

### Step 3: Check for Outdated Packages

#### Python
```bash
pip list --outdated
# Or with uv:
uv pip list --outdated
```

#### Node.js
```bash
npm outdated
# Or:
pnpm outdated
```

#### Go
```bash
go list -m -u all
```

#### Rust
```bash
# Install if needed: cargo install cargo-outdated
cargo outdated
```

### Step 4: License Compatibility Check

Identify licenses of all dependencies and flag potential issues:

**Permissive (generally safe)**:
- MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0, ISC, Unlicense

**Copyleft (review required)**:
- GPL-2.0, GPL-3.0, LGPL-2.1, LGPL-3.0, AGPL-3.0, MPL-2.0

**Flags**:
- AGPL in a SaaS product — may require source disclosure
- GPL in a proprietary product — likely incompatible
- No license specified — treat as all-rights-reserved, cannot use
- Mixed licenses — verify compatibility

Tools:
- **Node.js**: `license-checker` or `npm` with `--json` to extract licenses
- **Python**: `pip-licenses`
- **Rust**: `cargo deny check licenses`
- **Go**: `go-licenses`

### Step 5: Analyze and Recommend

For each issue found, provide:

1. **Package name and current version**
2. **Issue type**: vulnerability, outdated, license concern
3. **Severity**: critical, high, medium, low
4. **Recommended action**: update to specific version, replace, or accept risk
5. **Breaking change risk**: whether the update may require code changes

## Output Format

```markdown
## Dependency Audit Report

### Summary
- **Vulnerabilities**: X critical, X high, X medium, X low
- **Outdated packages**: X packages behind latest
- **License issues**: X packages flagged

### Vulnerabilities

| Package | Current | Fixed In | Severity | CVE | Description |
|---------|---------|----------|----------|-----|-------------|
| lodash  | 4.17.20 | 4.17.21  | High     | CVE-2021-23337 | Command injection via template |

### Outdated Packages

| Package | Current | Latest | Type | Breaking Changes |
|---------|---------|--------|------|-----------------|
| express | 4.18.2  | 5.0.0  | Major | Yes — see migration guide |
| axios   | 1.6.0   | 1.7.2  | Minor | No |

### License Concerns

| Package | License | Concern |
|---------|---------|---------|
| gpl-pkg | GPL-3.0 | Copyleft — may require source disclosure |

### Recommended Actions
1. **Immediate**: Update `lodash` to 4.17.21 (security fix, no breaking changes)
2. **Plan**: Evaluate migration to Express 5.x
3. **Review**: Assess GPL dependency compatibility with project license
```
