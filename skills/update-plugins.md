# Skill: Update Plugins

## Trigger

Use when the user asks to update, check, or manage Claude Code plugins. Also trigger on:
- "update plugins"
- "check for plugin updates"
- "install recommended plugins"
- "list plugins"
- "sync plugins"

## Instructions

### Step 1: Check Installed Plugins

List currently installed plugins:

```bash
# Parse installed plugins
python3 -c "
import json, os
path = os.path.expanduser('~/.claude/plugins/installed_plugins.json')
with open(path) as f:
    data = json.load(f)
for key, entries in sorted(data.get('plugins', {}).items()):
    name = key.split('@')[0]
    if entries:
        e = entries[0]
        sha = e.get('gitCommitSha', 'unknown')[:12]
        updated = e.get('lastUpdated', 'unknown')[:10]
        print(f'  {name:<25} {sha}  (updated: {updated})')
"
```

### Step 2: Update All Plugins

Update each installed plugin to the latest version:

```bash
# Update marketplace index first
claude plugin marketplace update

# Update each plugin
claude plugin update <plugin-name>
```

### Step 3: Check for Missing Recommended Plugins

The recommended plugin set is:

**Must-Haves:**
- `commit-commands` — Git commit, push, and PR workflows
- `code-review` — Code review for pull requests
- `claude-md-management` — CLAUDE.md file management and improvement
- `claude-code-setup` — Analyze codebases and recommend Claude Code automations
- `skill-creator` — Create, modify, and test skills

**Strongly Recommended:**
- `code-simplifier` — Simplify and refine code for clarity
- `huggingface-skills` — Hugging Face Hub operations, model training, datasets

**Design & Development:**
- `frontend-design` — Production-grade frontend interfaces with high design quality

**Workflow:**
- `ralph-loop` — Run recurring prompts or slash commands on intervals

**Language Support (install as needed):**
- `swift-lsp` — Swift language server integration
- `clangd-lsp` — C/C++ language server integration

Install any missing recommended plugins:
```bash
claude plugin install <plugin-name>
```

### Step 4: Batch Update Script

For convenience, use the update script in the claude-artifacts repo:

```bash
# List installed plugins
./update-plugins.sh --list

# Update all plugins
./update-plugins.sh

# Preview without changes
./update-plugins.sh --dry-run
```

### Step 5: Report

Output a summary of what was updated:

```
Plugin Update Summary
=====================
Updated:   5 plugins
Installed: 1 new plugin (frontend-design)
Skipped:   2 (already latest)

Restart Claude Code to apply updates.
```

Remind the user that Claude Code must be restarted to pick up plugin updates.
