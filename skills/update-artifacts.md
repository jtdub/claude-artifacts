# Skill: Update Artifacts

## Trigger

Use when the user asks to check for or pull updates to the claude-artifacts repo. Also trigger on:
- "update claude artifacts"
- "check for artifact updates"
- "pull latest best practices"
- "sync claude artifacts"
- "update templates"

## Instructions

### Step 1: Locate the Artifacts Repository

Search for the claude-artifacts repo in common locations:

```bash
# Check common paths
for dir in \
    ~/Documents/code/claude-artifacts \
    ~/code/claude-artifacts \
    ~/claude-artifacts \
    ~/repos/claude-artifacts \
    ~/projects/claude-artifacts; do
    if [ -d "$dir/.git" ]; then
        echo "Found: $dir"
        break
    fi
done
```

If not found, ask the user for the path or offer to clone it:
```bash
git clone https://github.com/<owner>/claude-artifacts.git ~/Documents/code/claude-artifacts
```

### Step 2: Check Current Status

```bash
cd /path/to/claude-artifacts

# Show current branch and status
git status --short

# Check if there are local modifications
git diff --stat

# Show current commit
git log --oneline -1

# Fetch latest from remote without merging
git fetch origin
```

### Step 3: Compare with Remote

```bash
# Count commits behind
BEHIND=$(git rev-list HEAD..origin/main --count)
AHEAD=$(git rev-list origin/main..HEAD --count)

echo "Current: $(git log --oneline -1)"
echo "Remote:  $(git log --oneline -1 origin/main)"
echo "Behind: $BEHIND commits"
echo "Ahead: $AHEAD commits"
```

Report the status:
- If up to date: "Artifacts are up to date."
- If behind: "Artifacts are $BEHIND commits behind. Updates available."
- If ahead: "Local has $AHEAD unpushed commits."
- If diverged: "Local and remote have diverged."

### Step 4: Show What Changed

If updates are available, show a summary of changes:

```bash
# Show commit log of new changes
git log --oneline HEAD..origin/main

# Show which files changed
git diff --stat HEAD..origin/main

# Show detailed changes to specific important files
git diff HEAD..origin/main -- claude-md-templates/ skills/ settings/
```

Summarize for the user:
- Which templates were updated
- New skills or guides added
- Settings changes
- Any breaking changes to the bootstrap script

### Step 5: Pull Updates (with user confirmation)

Before pulling, check for local changes:

```bash
# If there are local changes, stash them first
if ! git diff --quiet || ! git diff --cached --quiet; then
    echo "Local changes detected. Stashing before pull..."
    git stash push -m "Auto-stash before artifact update"
    STASHED=true
fi

# Pull latest
git pull origin main

# Restore local changes if stashed
if [ "$STASHED" = true ]; then
    echo "Restoring local changes..."
    git stash pop
fi
```

### Step 6: Re-bootstrap Current Project (optional)

After updating artifacts, offer to re-apply to the current project:

```
Artifacts updated. Would you like to:
1. Re-run bootstrap on the current project (will skip existing files)
2. Show diff of what changed in your language's template
3. Just view the changelog
```

If the user wants to re-bootstrap:
```bash
/path/to/claude-artifacts/bootstrap.sh --lang <language> --all /path/to/current/project
```

Note: The bootstrap script skips existing files, so this is safe to re-run.

### Step 7: Report

Output a summary:

```
Artifact Update Complete
========================
Repository: ~/Documents/code/claude-artifacts
Previous:   abc1234 (2025-01-10)
Updated to: def5678 (2025-01-15)

Changes pulled:
  - Updated Python template with uv 0.5 conventions
  - Added Swift CLAUDE.md template
  - New skill: dependency-check
  - Security guide: added SSRF section

Current project: /path/to/my/project
  - CLAUDE.md is based on Python template (version: abc1234)
  - Run 'bootstrap.sh' to re-apply latest template
```
