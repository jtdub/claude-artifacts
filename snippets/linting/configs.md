# Linting Configuration Snippets

Ready-to-use linter and formatter configurations.

## Python — Ruff

### `pyproject.toml`

```toml
[tool.ruff]
target-version = "py311"
line-length = 88

[tool.ruff.lint]
select = [
    "E",    # pycodestyle errors
    "W",    # pycodestyle warnings
    "F",    # pyflakes
    "I",    # isort
    "N",    # pep8-naming
    "UP",   # pyupgrade
    "B",    # flake8-bugbear
    "S",    # flake8-bandit (security)
    "A",    # flake8-builtins
    "C4",   # flake8-comprehensions
    "DTZ",  # flake8-datetimez
    "T20",  # flake8-print
    "SIM",  # flake8-simplify
    "TCH",  # flake8-type-checking
    "RUF",  # ruff-specific rules
]
ignore = [
    "E501",   # line too long (formatter handles this)
    "S101",   # assert usage (OK in tests)
]

[tool.ruff.lint.per-file-ignores]
"tests/**/*.py" = ["S101", "S106"]  # Allow assert and hardcoded passwords in tests

[tool.ruff.lint.isort]
known-first-party = ["mypackage"]

[tool.ruff.format]
quote-style = "double"
indent-style = "space"
```

### Standalone `ruff.toml`

```toml
target-version = "py311"
line-length = 88

[lint]
select = ["E", "W", "F", "I", "N", "UP", "B", "S", "A", "C4", "SIM", "RUF"]

[format]
quote-style = "double"
```

## Python — mypy

### `pyproject.toml`

```toml
[tool.mypy]
python_version = "3.11"
strict = true
warn_return_any = true
warn_unused_configs = true
disallow_untyped_defs = true
disallow_any_generics = true
check_untyped_defs = true

[[tool.mypy.overrides]]
module = "tests.*"
disallow_untyped_defs = false
```

## JavaScript / TypeScript — ESLint (Flat Config)

### `eslint.config.js`

```javascript
import eslint from "@eslint/js";
import tseslint from "typescript-eslint";
import prettier from "eslint-config-prettier";

export default tseslint.config(
  eslint.configs.recommended,
  ...tseslint.configs.strictTypeChecked,
  ...tseslint.configs.stylisticTypeChecked,
  prettier,
  {
    languageOptions: {
      parserOptions: {
        projectService: true,
        tsconfigRootDir: import.meta.dirname,
      },
    },
    rules: {
      "@typescript-eslint/no-unused-vars": [
        "error",
        { argsIgnorePattern: "^_" },
      ],
      "@typescript-eslint/no-explicit-any": "error",
      "@typescript-eslint/explicit-function-return-type": "off",
      "@typescript-eslint/consistent-type-imports": "error",
    },
  },
  {
    ignores: ["dist/", "node_modules/", "coverage/"],
  },
);
```

## JavaScript / TypeScript — Prettier

### `.prettierrc`

```json
{
  "semi": true,
  "trailingComma": "all",
  "singleQuote": false,
  "printWidth": 80,
  "tabWidth": 2,
  "endOfLine": "lf",
  "arrowParens": "always"
}
```

### `.prettierignore`

```
dist
node_modules
coverage
pnpm-lock.yaml
*.md
```

## JavaScript / TypeScript — Biome (ESLint + Prettier Alternative)

### `biome.json`

```json
{
  "$schema": "https://biomejs.dev/schemas/1.9.4/schema.json",
  "organizeImports": {
    "enabled": true
  },
  "formatter": {
    "enabled": true,
    "indentStyle": "space",
    "indentWidth": 2,
    "lineWidth": 80
  },
  "linter": {
    "enabled": true,
    "rules": {
      "recommended": true,
      "complexity": {
        "noExcessiveCognitiveComplexity": "error"
      },
      "security": {
        "noDangerouslySetInnerHtml": "error"
      },
      "suspicious": {
        "noExplicitAny": "error"
      }
    }
  },
  "files": {
    "ignore": ["dist", "node_modules", "coverage"]
  }
}
```

## Go — golangci-lint

### `.golangci.yml`

```yaml
run:
  timeout: 5m
  go: "1.22"

linters:
  enable:
    - errcheck        # Check error returns
    - govet           # Go vet checks
    - staticcheck     # Staticcheck suite
    - unused          # Unused code
    - gosimple        # Simplify code
    - ineffassign     # Ineffective assignments
    - typecheck       # Type checking
    - gocritic        # Opinionated linter
    - gofmt           # Format check
    - goimports       # Import organization
    - misspell        # Spelling
    - unconvert       # Unnecessary conversions
    - unparam         # Unused parameters
    - gosec           # Security checks
    - errname         # Error naming convention
    - errorlint       # Error wrapping
    - exhaustive      # Enum exhaustiveness
    - noctx           # HTTP requests without context
    - prealloc        # Slice preallocation
    - bodyclose       # HTTP body close

linters-settings:
  govet:
    enable-all: true
  gocritic:
    enabled-tags:
      - diagnostic
      - style
      - performance
  gosec:
    excludes:
      - G104  # Unhandled errors (covered by errcheck)
  errcheck:
    check-type-assertions: true
    check-blank: true

issues:
  exclude-rules:
    - path: _test\.go
      linters:
        - gosec
        - errcheck
  max-issues-per-linter: 0
  max-same-issues: 0
```

## Rust — Clippy

### `clippy.toml`

```toml
# Maximum cognitive complexity of a function
cognitive-complexity-threshold = 15

# Maximum number of lines in a function
too-many-lines-threshold = 100

# Maximum number of function arguments
too-many-arguments-threshold = 6
```

### Clippy configuration in `Cargo.toml`

```toml
[lints.clippy]
# Deny categories
correctness = { level = "deny" }
suspicious = { level = "deny" }
complexity = { level = "warn" }
perf = { level = "warn" }
style = { level = "warn" }

# Specific lints
unwrap_used = "deny"
expect_used = "warn"
panic = "deny"
todo = "warn"
dbg_macro = "deny"
```

## Rust — rustfmt

### `rustfmt.toml`

```toml
edition = "2021"
max_width = 100
tab_spaces = 4
use_field_init_shorthand = true
use_try_shorthand = true
```

## EditorConfig

### `.editorconfig`

Works across editors to enforce basic formatting:

```ini
root = true

[*]
charset = utf-8
end_of_line = lf
indent_style = space
indent_size = 4
insert_final_newline = true
trim_trailing_whitespace = true

[*.{js,jsx,ts,tsx,json,yaml,yml,css,scss,html}]
indent_size = 2

[*.md]
trim_trailing_whitespace = false

[*.go]
indent_style = tab

[Makefile]
indent_style = tab
```
