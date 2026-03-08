# CLAUDE.md — Rust Project Template

## Project Overview

<!-- Brief description of what this project does -->

## Language & Toolchain

- Rust stable (latest) — specify MSRV in `Cargo.toml` if needed
- Use `rustup` for toolchain management
- Edition: 2021 or later

## Dependencies

- Defined in `Cargo.toml` — use workspace dependencies for multi-crate projects
- Commit `Cargo.lock` for binaries, omit for libraries
- Audit dependencies: `cargo audit` in CI
- Prefer well-maintained crates with minimal transitive dependencies
- Use `cargo deny` for license and advisory checks

## Code Style & Linting

- **Formatter**: `rustfmt` (non-negotiable) — configure in `rustfmt.toml` if needed
- **Linter**: `clippy` with `-D warnings` in CI (deny all warnings)
- Run before every commit: `cargo fmt --check && cargo clippy -- -D warnings`
- Follow Rust API Guidelines: https://rust-lang.github.io/api-guidelines/

### Naming Conventions

- `snake_case` for functions, methods, variables, modules, crates
- `PascalCase` (UpperCamelCase) for types, traits, enum variants
- `SCREAMING_SNAKE_CASE` for constants and statics
- Lifetime names: short and descriptive (`'a`, `'ctx`, `'input`)

## Testing

- **Run tests**: `cargo test` (add `-- --nocapture` for stdout during development)
- **Doc tests**: ensure code examples in documentation compile and pass
- Unit tests: `#[cfg(test)] mod tests` within source files
- Integration tests: `tests/` directory at crate root
- Use `#[should_panic(expected = "...")]` for panic tests
- Use `proptest` or `quickcheck` for property-based testing where appropriate
- Minimum coverage target: focus on critical paths and edge cases

```rust
#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parse_valid_config() {
        let input = r#"{"port": 8080}"#;
        let config = Config::parse(input).unwrap();
        assert_eq!(config.port, 8080);
    }

    #[test]
    fn parse_empty_input_returns_error() {
        let result = Config::parse("");
        assert!(result.is_err());
        assert!(result.unwrap_err().to_string().contains("empty input"));
    }
}
```

## Project Structure

### Single Crate

```
project/
├── src/
│   ├── main.rs or lib.rs
│   ├── config.rs
│   └── ...
├── tests/                    # Integration tests
├── benches/                  # Benchmarks
├── Cargo.toml
├── CLAUDE.md
└── README.md
```

### Workspace

```
project/
├── Cargo.toml               # [workspace] definition
├── crates/
│   ├── core/
│   ├── api/
│   └── cli/
├── CLAUDE.md
└── README.md
```

## Error Handling

- **Libraries**: use `thiserror` for custom error types with `#[derive(Error)]`
- **Applications**: use `anyhow` for convenient error propagation
- **Never** use `.unwrap()` or `.expect()` in production code paths
- Use `.unwrap()` only in tests or where the invariant is proven and documented
- Use the `?` operator for propagation — keep error chains intact
- Provide context when converting errors

```rust
// Library — typed errors
#[derive(Debug, thiserror::Error)]
pub enum ConfigError {
    #[error("failed to read config file: {path}")]
    ReadFile { path: PathBuf, #[source] source: io::Error },
    #[error("invalid config format")]
    InvalidFormat(#[from] serde_json::Error),
}

// Application — anyhow for convenience
fn load_config(path: &Path) -> anyhow::Result<Config> {
    let contents = fs::read_to_string(path)
        .with_context(|| format!("reading config from {}", path.display()))?;
    let config: Config = serde_json::from_str(&contents)?;
    Ok(config)
}
```

## Safety & Security

- **Minimize `unsafe`** — every `unsafe` block must have a `// SAFETY:` comment explaining the invariant
- Prefer safe abstractions over raw pointers
- Run `cargo audit` regularly for known vulnerabilities
- Use `cargo deny` to check licenses and advisories
- Never trust external input — validate at system boundaries
- Use `secrecy` crate for sensitive values (prevents accidental logging)
- Avoid `std::process::Command` with shell interpretation — use explicit args

```rust
// Good — explicit args
Command::new("git").args(["log", "--oneline"]).output()?;

// Bad — shell injection risk
Command::new("sh").args(["-c", &format!("git log {}", user_input)]).output()?;
```

## Performance

- **Profile before optimizing** — use `criterion` for benchmarks, `flamegraph` for profiling
- Prefer `&str` over `String` in function parameters
- Use `Cow<'_, str>` when ownership is conditional
- Avoid unnecessary allocations — use iterators and `collect()` at the end
- Prefer stack allocation over heap where sizes are known
- Use `#[inline]` sparingly — let the compiler decide

## Async (if applicable)

- Use `tokio` as the async runtime (or `async-std` if project convention)
- Never block the async runtime — use `spawn_blocking` for CPU-intensive work
- Use `tokio::select!` for concurrent operations with cancellation
- Prefer `Stream` for async iteration

## Documentation

- `///` doc comments on all public items
- Include examples in doc comments (they become tests)
- Use `//!` for module-level documentation
- Run `cargo doc --no-deps --open` to review

## Git Workflow

- Branch naming: `type/short-description` (e.g., `feat/user-auth`, `fix/null-pointer`)
- Commit messages: conventional commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`)
- Squash merge feature branches
