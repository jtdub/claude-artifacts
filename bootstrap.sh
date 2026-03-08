#!/usr/bin/env bash
# bootstrap.sh — Set up Claude Code artifacts in a project
#
# Usage:
#   ./bootstrap.sh [--lang LANGUAGE] [--all] [--hooks] [--settings] [TARGET_DIR]
#
# Examples:
#   ./bootstrap.sh --lang python /path/to/my/project
#   ./bootstrap.sh --lang cpp --hooks --settings .
#   ./bootstrap.sh --all /path/to/my/project
#   ./bootstrap.sh                    # Auto-detect language in current dir
#
# Options:
#   --lang LANG    Language template to use (python, typescript, go, rust, swift, cpp, c)
#   --all          Copy everything: template, hooks, settings, linting configs
#   --hooks        Also copy hook configurations
#   --settings     Also copy settings files
#   --dry-run      Show what would be done without making changes
#   -h, --help     Show this help message

set -euo pipefail

# Resolve the directory where this script lives (the artifacts repo)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Defaults
LANG=""
TARGET_DIR=""
COPY_HOOKS=false
COPY_SETTINGS=false
DRY_RUN=false
COPY_ALL=false

# Colors (if terminal supports them)
if [ -t 1 ]; then
    GREEN='\033[0;32m'
    YELLOW='\033[0;33m'
    RED='\033[0;31m'
    BLUE='\033[0;34m'
    NC='\033[0m'
else
    GREEN='' YELLOW='' RED='' BLUE='' NC=''
fi

info()  { echo -e "${GREEN}[+]${NC} $*"; }
warn()  { echo -e "${YELLOW}[!]${NC} $*"; }
error() { echo -e "${RED}[x]${NC} $*" >&2; }
debug() { echo -e "${BLUE}[.]${NC} $*"; }

usage() {
    head -n 16 "$0" | tail -n 14 | sed 's/^# \?//'
    exit 0
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        --lang)
            LANG="$2"
            shift 2
            ;;
        --all)
            COPY_ALL=true
            COPY_HOOKS=true
            COPY_SETTINGS=true
            shift
            ;;
        --hooks)
            COPY_HOOKS=true
            shift
            ;;
        --settings)
            COPY_SETTINGS=true
            shift
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        -h|--help)
            usage
            ;;
        -*)
            error "Unknown option: $1"
            usage
            ;;
        *)
            TARGET_DIR="$1"
            shift
            ;;
    esac
done

# Default target directory to current directory
TARGET_DIR="${TARGET_DIR:-.}"
TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"

# --- Language detection ---

detect_language() {
    local dir="$1"
    local detected=""

    # Check for language-specific files (most specific first)
    if [ -f "$dir/Cargo.toml" ]; then
        detected="rust"
    elif find "$dir" -maxdepth 2 -name "*.xcodeproj" -print -quit 2>/dev/null | grep -q .; then
        # Xcode project found — this is an iOS/macOS app
        detected="swiftui-ios"
    elif [ -f "$dir/Package.swift" ] || find "$dir" -maxdepth 2 -name "*.swift" -print -quit 2>/dev/null | grep -q .; then
        detected="swift"
    elif [ -f "$dir/go.mod" ]; then
        detected="go"
    elif [ -f "$dir/pyproject.toml" ] || [ -f "$dir/setup.py" ] || [ -f "$dir/requirements.txt" ] || [ -f "$dir/Pipfile" ]; then
        detected="python"
    elif [ -f "$dir/tsconfig.json" ]; then
        detected="typescript"
    elif [ -f "$dir/package.json" ]; then
        detected="typescript"
    elif [ -f "$dir/CMakeLists.txt" ] || [ -f "$dir/Makefile" ]; then
        # Check for C vs C++ by looking at file extensions
        if find "$dir/src" "$dir" -maxdepth 2 -name "*.cpp" -o -name "*.cxx" -o -name "*.cc" -o -name "*.hpp" 2>/dev/null | grep -q .; then
            detected="cpp"
        elif find "$dir/src" "$dir" -maxdepth 2 -name "*.c" -not -name "*.cpp" -not -name "*.cc" 2>/dev/null | grep -q .; then
            detected="c"
        fi
    fi

    echo "$detected"
}

# Map language names to template files
template_file_for() {
    local lang="$1"
    case "$lang" in
        python|py)       echo "python.md" ;;
        typescript|ts|javascript|js) echo "typescript.md" ;;
        go|golang)       echo "go.md" ;;
        rust|rs)         echo "rust.md" ;;
        swiftui-ios|ios) echo "swiftui-ios.md" ;;
        swift)           echo "swift.md" ;;
        cpp|c++|cxx)     echo "cpp.md" ;;
        c)               echo "c.md" ;;
        *)               echo "" ;;
    esac
}

normalize_lang() {
    local lang="$1"
    case "$lang" in
        python|py)       echo "python" ;;
        typescript|ts|javascript|js) echo "typescript" ;;
        go|golang)       echo "go" ;;
        rust|rs)         echo "rust" ;;
        swiftui-ios|ios) echo "swiftui-ios" ;;
        swift)           echo "swift" ;;
        cpp|c++|cxx)     echo "cpp" ;;
        c)               echo "c" ;;
        *)               echo "$lang" ;;
    esac
}

# --- Copy helpers ---

copy_file() {
    local src="$1"
    local dst="$2"
    local label="${3:-}"

    if [ ! -f "$src" ]; then
        warn "Source not found: $src"
        return 1
    fi

    if [ "$DRY_RUN" = true ]; then
        debug "[dry-run] Would copy: $src -> $dst"
        return 0
    fi

    if [ -f "$dst" ]; then
        warn "File exists: $dst — skipping (use --force to overwrite in future)"
        return 0
    fi

    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
    info "Created: $dst${label:+ ($label)}"
}

# --- Main ---

echo ""
echo "Claude Artifacts Bootstrap"
echo "========================="
echo ""

# Auto-detect language if not specified
if [ -z "$LANG" ]; then
    LANG="$(detect_language "$TARGET_DIR")"
    if [ -z "$LANG" ]; then
        error "Could not detect project language in $TARGET_DIR"
        echo ""
        echo "Specify a language with --lang:"
        echo "  python, typescript, go, rust, swift, swiftui-ios (or ios), cpp, c"
        echo ""
        exit 1
    fi
    info "Detected language: $LANG"
else
    LANG="$(normalize_lang "$LANG")"
    info "Using language: $LANG"
fi

info "Target directory: $TARGET_DIR"
echo ""

# 1. Copy CLAUDE.md template
TEMPLATE_FILE="$(template_file_for "$LANG")"
if [ -n "$TEMPLATE_FILE" ]; then
    copy_file \
        "$SCRIPT_DIR/claude-md-templates/$TEMPLATE_FILE" \
        "$TARGET_DIR/CLAUDE.md" \
        "CLAUDE.md template for $LANG"
else
    error "No template found for language: $LANG"
    exit 1
fi

# 2. Copy linting configs based on language
case "$LANG" in
    cpp|c)
        copy_file \
            "$SCRIPT_DIR/snippets/linting/clang-format" \
            "$TARGET_DIR/.clang-format" \
            "clang-format config"
        copy_file \
            "$SCRIPT_DIR/snippets/linting/clang-tidy" \
            "$TARGET_DIR/.clang-tidy" \
            "clang-tidy config"
        ;;
    swiftui-ios|swift)
        copy_file \
            "$SCRIPT_DIR/snippets/linting/swiftlint.yml" \
            "$TARGET_DIR/.swiftlint.yml" \
            "SwiftLint config"
        ;;
esac

# Always copy .editorconfig if it doesn't exist
if [ ! -f "$TARGET_DIR/.editorconfig" ] && [ "$DRY_RUN" = false ]; then
    cat > "$TARGET_DIR/.editorconfig" << 'EDITORCONFIG'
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
EDITORCONFIG
    info "Created: $TARGET_DIR/.editorconfig"
elif [ "$DRY_RUN" = true ]; then
    debug "[dry-run] Would create: $TARGET_DIR/.editorconfig"
fi

# 3. Copy hook configurations
if [ "$COPY_HOOKS" = true ] || [ "$COPY_ALL" = true ]; then
    echo ""
    info "Setting up Claude Code hooks..."
    mkdir -p "$TARGET_DIR/.claude"

    # Build hooks config based on language
    if [ "$DRY_RUN" = false ] && [ ! -f "$TARGET_DIR/.claude/settings.json" ]; then
        case "$LANG" in
            python)
                LINT_CMD="ruff check --fix . && ruff format ."
                TEST_CMD="pytest --tb=short -q"
                AUDIT_CMD="pip-audit 2>/dev/null || true"
                ;;
            typescript|javascript)
                LINT_CMD="npx eslint --fix . && npx prettier --write ."
                TEST_CMD="npx vitest run 2>/dev/null || npx jest --bail 2>/dev/null || true"
                AUDIT_CMD="npm audit --audit-level=high 2>/dev/null || true"
                ;;
            go)
                LINT_CMD="gofmt -w . && golangci-lint run ./..."
                TEST_CMD="go test ./..."
                AUDIT_CMD="govulncheck ./... 2>/dev/null || true"
                ;;
            rust)
                LINT_CMD="cargo fmt && cargo clippy -- -D warnings"
                TEST_CMD="cargo test"
                AUDIT_CMD="cargo audit 2>/dev/null || true"
                ;;
            swiftui-ios)
                LINT_CMD="swiftlint lint --strict 2>/dev/null || true"
                TEST_CMD=""
                AUDIT_CMD=""
                ;;
            swift)
                LINT_CMD="swift-format format --in-place --recursive . 2>/dev/null && swiftlint 2>/dev/null || true"
                TEST_CMD="swift test 2>/dev/null || true"
                AUDIT_CMD=""
                ;;
            cpp|c)
                LINT_CMD="find src -name '*.cpp' -o -name '*.hpp' -o -name '*.c' -o -name '*.h' | xargs clang-format -i 2>/dev/null || true"
                TEST_CMD="cmake --build build --target test 2>/dev/null || ctest --test-dir build --output-on-failure 2>/dev/null || true"
                AUDIT_CMD=""
                ;;
            *)
                LINT_CMD=""
                TEST_CMD=""
                AUDIT_CMD=""
                ;;
        esac

        cat > "$TARGET_DIR/.claude/settings.json" << SETTINGS
{
  "hooks": {
    "PreCommit": [
      {
        "command": "gitleaks protect --staged --no-banner 2>/dev/null || true",
        "blocking": true
      }${LINT_CMD:+,
      {
        "command": "$LINT_CMD",
        "blocking": true
      }}${AUDIT_CMD:+,
      {
        "command": "$AUDIT_CMD",
        "blocking": false
      }}
    ]
  }
}
SETTINGS
        info "Created: $TARGET_DIR/.claude/settings.json (hooks for $LANG)"
    elif [ "$DRY_RUN" = true ]; then
        debug "[dry-run] Would create: $TARGET_DIR/.claude/settings.json"
    fi
fi

# 4. Copy settings rules
if [ "$COPY_SETTINGS" = true ] || [ "$COPY_ALL" = true ]; then
    echo ""
    info "Copying settings references..."
    mkdir -p "$TARGET_DIR/.claude"
    copy_file \
        "$SCRIPT_DIR/settings/security.json" \
        "$TARGET_DIR/.claude/security-reference.json" \
        "security settings reference"
    copy_file \
        "$SCRIPT_DIR/settings/best-practices.json" \
        "$TARGET_DIR/.claude/best-practices-reference.json" \
        "best practices reference"
fi

# Summary
echo ""
echo "========================="
info "Bootstrap complete!"
echo ""
echo "Next steps:"
echo "  1. Review and customize $TARGET_DIR/CLAUDE.md for your project"
echo "  2. Fill in the 'Project Overview' section"
echo "  3. Adjust tool versions and conventions to match your setup"
if [ "$COPY_HOOKS" = true ] || [ "$COPY_ALL" = true ]; then
    echo "  4. Review .claude/settings.json hooks and adjust commands"
fi
echo ""
