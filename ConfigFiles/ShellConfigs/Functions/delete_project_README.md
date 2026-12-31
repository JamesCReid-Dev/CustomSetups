# delete_project

Delete a project and all related interface points (GitHub, Jira, Confluence, abbreviations, and JSON aliases).

## Overview

`delete_project` performs a comprehensive cleanup of a project by removing it from all systems where it was created by `new_project`. It handles 6 deletion steps in reverse order of creation:

1. **Local project directory** — Removes the project folder
2. **Jira project** — Deletes the Jira project (if `acli` is installed)
3. **Confluence space** — Archives the Confluence space (if `acli` is installed)
4. **GitHub repository** — Deletes the GitHub repo
5. **Fish abbreviation** — Removes the shorthand abbreviation
6. **JSON alias entry** — Removes the entry from `command_aliases.json`

## Usage

### Interactive Mode (with prompts)

```fish
delete_project
```

### Non-Interactive Mode (with arguments)

```fish
delete_project <project_name> <shortcut>
```

### Dry Run (preview only)

```fish
delete_project --dry-run [<project_name>] [<shortcut>]
```

## Arguments

| Argument | Description | Required |
|----------|-------------|----------|
| `--dry-run` | Preview what would be deleted without making changes | Optional |
| `<project_name>` | Name of the project (GitHub repo & folder name) | Optional (prompts if omitted) |
| `<shortcut>` | Abbreviation for the project (e.g., `myproj`) | Optional (prompts if omitted) |

## Behavior

### Prerequisite Checks

The function validates the following before proceeding:

1. **`gh`** (GitHub CLI) must be installed and authenticated
2. **`jq`** must be installed for JSON manipulation
3. **Alias file** must exist and contain valid JSON
4. **acli** (Atlassian CLI) is optional — if installed, Jira/Confluence deletion is attempted

### Authentication

- Automatically configures Jira and Confluence authentication from the secrets file (`.env.secrets`)
- If authentication tokens are missing, the corresponding deletion steps are skipped

### Metadata Resolution

The function reads `.project-meta.json` from the project directory to find:
- GitHub repository name
- Jira project key
- Confluence space key

If the metadata file doesn't exist, it derives the Jira/Confluence keys from the project name.

### Deletion Order

Deletions occur in reverse creation order:
1. Local directory → 2. Jira → 3. Confluence → 4. GitHub → 5. Abbreviation → 6. JSON alias

### Conflict Handling

- **Dry run**: Shows what would be deleted without making changes
- **Interactive confirmation**: Prompts before deletion (unless `--dry-run` or arguments are provided)
- **Partial failure**: Continues with remaining steps even if one fails, reports count at end

## Output Summary

After completion, you will see:

```
==============================================
  Deletion Results
==============================================
  Deleted:  6
  Skipped:  0
  Failed:   0
==============================================
Project 'myproject' deletion complete.
```

- **Deleted**: Number of items successfully removed
- **Skipped**: Number of items that didn't exist (already removed)
- **Failed**: Number of items that failed to remove (non-zero exit code)

## Requirements

- **GitHub CLI** (`gh`) — authenticated
- **jq** — for JSON manipulation
- **acli** (optional) — for Jira/Confluence management
- **`.env.secrets`** file — for acli authentication tokens (optional, Jira/Confluence steps skip if unavailable)

## Configuration

### Alias File Location

```json
~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Aliases/command_aliases.json
```

### Secrets File Location

```
~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/.env.secrets
```

Required variables (if using Jira/Confluence):
```bash
export ATLAS_JIRA_API_TOKEN="your_token"
export ATLAS_CONFLUENCE_API_TOKEN="your_token"
```

## Error Handling

The function exits with a non-zero status if:

- `gh`, `jq` are not installed or not in PATH
- GitHub authentication has failed
- Alias file is missing or contains invalid JSON
- One or more deletion steps failed (reports count in summary)

## Examples

### Delete a project interactively

```fish
delete_project
# Prompts: Enter project name → Enter shortcut → Confirm deletion
```

### Delete a project non-interactively

```fish
delete_project myproject mp
```

### Preview what would be deleted

```fish
delete_project --dry-run myproject mp
# Shows summary without making any changes
```

## Notes

- The function is the companion to `new_project` — it reverses all creation steps
- Jira project is deleted, Confluence space is archived
- Fish abbreviations are removed from the current session
- JSON alias entries are removed from the aliases file (with backup verification)
- No backup is kept of the local project directory — it is permanently removed
