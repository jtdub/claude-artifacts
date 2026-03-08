# CLAUDE.md — Go Project Template

## Project Overview

<!-- Brief description of what this project does -->

## Language & Runtime

- Go 1.22+ required
- Use Go modules (`go.mod`) for dependency management
- Target the minimum Go version that supports required features

## Dependencies

- Keep dependencies minimal — Go standard library is extensive
- Run `go mod tidy` after adding/removing dependencies
- Commit `go.sum` to version control
- Vet new dependencies: check maintenance status, license, and transitive deps

## Code Style & Linting

- **Formatter**: `gofmt` (non-negotiable) — also use `goimports` for import organization
- **Linter**: `golangci-lint` with a `.golangci.yml` config
- **Static analysis**: `go vet` and `staticcheck`
- Run before every commit: `golangci-lint run ./...`
- Zero lint warnings in CI

### Naming Conventions

- `camelCase` for unexported, `PascalCase` for exported
- Short, meaningful variable names (especially receivers: `s` for `Server`, `r` for `Reader`)
- Interfaces: name by behavior + `-er` suffix (`Reader`, `Writer`, `Handler`)
- Avoid stuttering: `http.Server`, not `http.HTTPServer`
- Acronyms are all-caps: `ID`, `HTTP`, `URL` (not `Id`, `Http`, `Url`)

## Testing

- **Framework**: `testing` standard library (no external framework required)
- **Run tests**: `go test ./...` (add `-race` in CI)
- **Coverage**: `go test -coverprofile=coverage.out ./...`
- Use table-driven tests as the default pattern
- Test file naming: `foo_test.go` alongside `foo.go`
- Use `testdata/` directories for test fixtures
- Use `t.Helper()` in test helper functions
- Use `t.Parallel()` where tests are independent

```go
func TestParseConfig(t *testing.T) {
    tests := []struct {
        name    string
        input   string
        want    Config
        wantErr bool
    }{
        {
            name:  "valid config",
            input: `{"port": 8080}`,
            want:  Config{Port: 8080},
        },
        {
            name:    "empty input",
            input:   "",
            wantErr: true,
        },
    }
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            t.Parallel()
            got, err := ParseConfig(tt.input)
            if (err != nil) != tt.wantErr {
                t.Errorf("ParseConfig() error = %v, wantErr %v", err, tt.wantErr)
                return
            }
            if got != tt.want {
                t.Errorf("ParseConfig() = %v, want %v", got, tt.want)
            }
        })
    }
}
```

## Project Structure

```
project/
├── cmd/
│   └── appname/
│       └── main.go          # Entry point
├── internal/                 # Private packages
│   ├── handler/
│   ├── service/
│   └── repository/
├── pkg/                      # Public packages (if any)
├── go.mod
├── go.sum
├── CLAUDE.md
└── README.md
```

- `cmd/` — Application entry points (one `main.go` per binary)
- `internal/` — Private code that cannot be imported by other modules
- `pkg/` — Public library code (only if this is a library)
- Avoid deeply nested packages — keep it flat

## Error Handling

- **Always** check errors — never use `_` for error returns unless documented
- **Never** `panic()` in library code — only in `main()` for truly unrecoverable situations
- Wrap errors with context using `fmt.Errorf("operation failed: %w", err)`
- Use sentinel errors (`var ErrNotFound = errors.New("not found")`) for expected error conditions
- Check errors with `errors.Is()` and `errors.As()`, not string comparison
- Return errors, don't log and return — the caller decides how to handle

```go
// Good
if err := db.Save(user); err != nil {
    return fmt.Errorf("saving user %s: %w", user.ID, err)
}

// Bad — loses context, double-logs
if err := db.Save(user); err != nil {
    log.Println("error:", err)
    return err
}
```

## Concurrency

- Always use `context.Context` as the first parameter for cancellation/timeouts
- Protect shared state with `sync.Mutex` or prefer channels
- Use `errgroup.Group` for managing goroutine lifecycles
- Never start goroutines without a clear shutdown path
- Use `go vet` and `-race` detector to catch race conditions
- Prefer `sync.Once` for lazy initialization

## Security

- **Never** use `unsafe` package unless performance-critical and thoroughly reviewed
- **Always** validate external input (HTTP params, file contents, env vars)
- Use `html/template` (not `text/template`) for HTML output
- Use parameterized queries with `database/sql` — never string concatenation
- Use `crypto/rand` for secrets, not `math/rand`
- Set timeouts on all HTTP clients and servers
- Run `govulncheck` in CI for known vulnerabilities

```go
// Good — parameterized
db.QueryRow("SELECT * FROM users WHERE id = $1", userID)

// Bad — injection
db.QueryRow(fmt.Sprintf("SELECT * FROM users WHERE id = '%s'", userID))
```

## Logging

- Use `log/slog` (Go 1.21+) for structured logging
- Log at appropriate levels: Debug, Info, Warn, Error
- Include relevant context (request ID, user ID, operation)
- Never log secrets, tokens, or passwords

## Git Workflow

- Branch naming: `type/short-description` (e.g., `feat/user-auth`, `fix/null-pointer`)
- Commit messages: conventional commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`)
- Squash merge feature branches
