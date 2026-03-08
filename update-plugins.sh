#!/usr/bin/env bash
# update-plugins.sh — Update all installed Claude Code plugins
#
# Usage:
#   ./update-plugins.sh [--dry-run] [--list]
#
# Options:
#   --dry-run    Show what would be updated without making changes
#   --list       List installed plugins and exit
#   -h, --help   Show this help message

set -euo pipefail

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

DRY_RUN=false
LIST_ONLY=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)  DRY_RUN=true; shift ;;
        --list)     LIST_ONLY=true; shift ;;
        -h|--help)
            head -n 10 "$0" | tail -n 8 | sed 's/^# \?//'
            exit 0
            ;;
        *)
            error "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Recommended plugins manifest
RECOMMENDED_PLUGINS=(
    # Must-Haves
    "commit-commands"
    "code-review"
    "claude-md-management"
    "claude-code-setup"
    "skill-creator"
    # Strongly Recommended
    "code-simplifier"
    "huggingface-skills"
    # Design & Development
    "frontend-design"
    # Workflow
    "ralph-loop"
)

INSTALLED_PLUGINS_FILE="$HOME/.claude/plugins/installed_plugins.json"

echo ""
echo "Claude Code Plugin Manager"
echo "=========================="
echo ""

# Check if installed_plugins.json exists
if [ ! -f "$INSTALLED_PLUGINS_FILE" ]; then
    error "No installed plugins found at $INSTALLED_PLUGINS_FILE"
    echo ""
    echo "Install plugins with: claude plugin install <plugin-name>"
    exit 1
fi

# Extract installed plugin names
if command -v python3 &>/dev/null; then
    INSTALLED=$(python3 -c "
import json, sys
with open('$INSTALLED_PLUGINS_FILE') as f:
    data = json.load(f)
plugins = data.get('plugins', {})
for key in sorted(plugins.keys()):
    name = key.split('@')[0]
    entries = plugins[key]
    if entries:
        e = entries[0]
        sha = e.get('gitCommitSha', 'unknown')[:12]
        updated = e.get('lastUpdated', 'unknown')[:10]
        scope = e.get('scope', 'unknown')
        print(f'{name}|{sha}|{updated}|{scope}')
")
elif command -v jq &>/dev/null; then
    INSTALLED=$(jq -r '.plugins | to_entries[] | .key as $k | .value[0] | "\($k | split("@")[0])|\(.gitCommitSha[:12])|\(.lastUpdated[:10])|\(.scope)"' "$INSTALLED_PLUGINS_FILE" | sort)
else
    error "Requires python3 or jq to parse plugin data"
    exit 1
fi

if [ "$LIST_ONLY" = true ]; then
    echo "Installed plugins:"
    echo ""
    printf "  %-25s %-14s %-12s %s\n" "PLUGIN" "COMMIT" "UPDATED" "SCOPE"
    printf "  %-25s %-14s %-12s %s\n" "------" "------" "-------" "-----"
    while IFS='|' read -r name sha updated scope; do
        printf "  %-25s %-14s %-12s %s\n" "$name" "$sha" "$updated" "$scope"
    done <<< "$INSTALLED"
    echo ""

    # Show missing recommended plugins
    MISSING=()
    while IFS='|' read -r name _ _ _; do
        INSTALLED_NAMES+=("$name")
    done <<< "$INSTALLED"

    for plugin in "${RECOMMENDED_PLUGINS[@]}"; do
        found=false
        for installed in "${INSTALLED_NAMES[@]}"; do
            if [ "$plugin" = "$installed" ]; then
                found=true
                break
            fi
        done
        if [ "$found" = false ]; then
            MISSING+=("$plugin")
        fi
    done

    if [ ${#MISSING[@]} -gt 0 ]; then
        warn "Missing recommended plugins:"
        for m in "${MISSING[@]}"; do
            echo "    $m"
        done
        echo ""
        echo "  Install with: claude plugin install <name>"
    fi
    exit 0
fi

# Update plugins
echo "Updating plugins..."
echo ""

UPDATED=0
FAILED=0
SKIPPED=0

while IFS='|' read -r name sha updated scope; do
    if [ "$DRY_RUN" = true ]; then
        debug "[dry-run] Would update: $name (current: $sha, updated: $updated)"
        continue
    fi

    info "Updating $name..."
    if claude plugin update "$name" --scope "$scope" 2>&1; then
        UPDATED=$((UPDATED + 1))
    else
        warn "Failed to update $name (may already be latest)"
        SKIPPED=$((SKIPPED + 1))
    fi
done <<< "$INSTALLED"

echo ""

# Install missing recommended plugins
INSTALLED_NAMES=()
while IFS='|' read -r name _ _ _; do
    INSTALLED_NAMES+=("$name")
done <<< "$INSTALLED"

MISSING=()
for plugin in "${RECOMMENDED_PLUGINS[@]}"; do
    found=false
    for installed in "${INSTALLED_NAMES[@]}"; do
        if [ "$plugin" = "$installed" ]; then
            found=true
            break
        fi
    done
    if [ "$found" = false ]; then
        MISSING+=("$plugin")
    fi
done

if [ ${#MISSING[@]} -gt 0 ]; then
    echo ""
    warn "Missing recommended plugins:"
    for m in "${MISSING[@]}"; do
        if [ "$DRY_RUN" = true ]; then
            debug "[dry-run] Would install: $m"
        else
            info "Installing $m..."
            claude plugin install "$m" --scope user 2>&1 || warn "Failed to install $m"
        fi
    done
fi

# Update marketplace
echo ""
info "Updating marketplace index..."
if [ "$DRY_RUN" = true ]; then
    debug "[dry-run] Would update marketplace"
else
    claude plugin marketplace update 2>&1 || true
fi

echo ""
echo "=========================="
if [ "$DRY_RUN" = true ]; then
    info "Dry run complete. No changes made."
else
    info "Plugin update complete!"
    echo ""
    echo "Restart Claude Code to apply updates."
fi
echo ""
