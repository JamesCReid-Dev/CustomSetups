# new_project

Create a new project with GitHub repo, local directory, Git init, aliases, Jira project, and Confluence space — all in one workflow.

## Overview

`new_project` is a comprehensive project creation wizard that sets up a complete development environment in a single command. It handles GitHub repository creation, local directory setup, Git initialization, alias registration, Jira/Confluence integration, and generates a README.md with project links.

## Usage

```fish
new_project                                  # Interactive mode (prompts for everything)
new_project <project_name> <shortcut>        # Non-interactive (prompts for visibility)
new_project <project_name> <shortcut> public # Non-interactive (all arguments provided)
new_project --debug                          # Debug mode (prompts at each step)
```

## Arguments

| Argument | Description | Required |
|----------|-------------|----------|
| `--debug` | Enable debug mode — pauses at each step for inspection | Optional |
| `<project_name>` | Name of the project (GitHub repo & folder name) | Optional (prompts if omitted) |
| `<shortcut>` | Abbreviation for the project (e.g., `myproj`) | Optional (prompts if omitted) |
| `<visibility>` | GitHub repo visibility: `private` or `public` | Optional (defaults to `private`) |

## Steps Performed

The function creates the following resources in order:

| Step | Action | Details |
|------|--------|---------|
| 1 | Prompt for project name | Validates alphanumeric characters, dots, underscores, hyphens |
| 2 | Prompt for shortcut | Validates alphanumeric characters, underscores, hyphens |
| 3 | Create GitHub repository | Creates repo with specified visibility |
| 4 | Create local directory | Creates `~/Documents/SW_DEV/Projects/<project_name>` |
| 5 | Git init + remote + fetch | Initializes Git, sets remote, fetches, checks out main |
| 6 | Update aliases | Adds shortcut to `command_aliases.json` and registers live abbr |
| 6.5 | Create Jira project | Creates Jira project with generated key (if `acli` is installed) |
| 6.6 | Create Confluence space | Creates Confluence space derived from Jira key (if `acli` is installed) |
| 7 | Change directory | `cd` into the new project directory |
| 8 | Write metadata | Saves `.project-meta.json` with project information |
| 9 | Write README | Generates `README.md` with a Project Links section (GitHub, Jira, Confluence) |

## Prerequisites

### Required Commands

| Command | Purpose |
|---------|---------|
| `gh` | GitHub CLI — repo creation and authentication |
| `git` (2.28+) | Git version control — repo initialization |
| `jq` | JSON manipulation — alias file updates |

### Required Configuration

```bash
# GitHub CLI must be authenticated
gh auth login

# Secrets file for Jira/Confluence (optional but recommended)
# Location: ~/.config/fish/Functions/.env.secrets
export ATLAS_JIRA_API_TOKEN="your_token"
export ATLAS_CONFLUENCE_API_TOKEN="your_token"
```

### Required Files

| File | Purpose |
|------|---------|
| `command_aliases.json` | JSON file for project shortcuts |
| `.env.secrets` (optional) | API tokens for Atlassian CLI |

## Alias File Location

```
~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Aliases/command_aliases.json
```

## Secrets File Location

```
~/.config/fish/Functions/.env.secrets
```

The function searches for this file in multiple locations:
1. `~/.config/fish/Functions/.env.secrets`
2. `~/.config/fish/functions/.env.secrets`
3. `~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/.env.secrets`

## Jira Project Key Generation

Keys are derived from the project name:
1. Take first 10 characters of project name
2. Convert to uppercase
3. Remove non-alphanumeric characters
4. Replace leading digit with underscore
5. Truncate to 10 characters max

Example: `my-awesome-project` → `MYAWESUMPR`

## Confluence Space Key Generation

Keys are derived from the Jira key:
1. Take first 5 characters of Jira key
2. Append "DOC"
3. Truncate to 255 characters max

Example: Jira key `MYAWESUMPR` → Confluence key `MYAWEDO`

## Project Metadata

After successful creation, a `.project-meta.json` file is written to the project directory:

```json
{
    "project_name": "myproject",
    "shortcut_name": "myproj",
    "github_repo": "username/myproject",
    "jira_key": "MYAWESUMPR",
    "confluence_key": "MYAWEDO",
    "created_at": "2025-01-15T10:30:00Z"
}
```

## Error Handling & Cleanup

- **Invalid JSON**: Aborts before making any changes
- **Failed creation**: Runs `cleanup` function to reverse any partial changes
- **Dry-run equivalent**: Use `--debug` to pause and inspect before proceeding
- **Conflict detection**: Warns if shortcut or repo already exists and asks for confirmation

## Error Handling

The function exits with a non-zero status if:

- Required commands (`gh`, `git`, `jq`) are not installed or not in PATH
- GitHub authentication has failed
- Git version is less than 2.28
- Alias file is missing or contains invalid JSON
- Jira/Confluence tokens are missing (when `acli` is installed)
- Any creation step fails (cleanup is triggered)

## Examples

### Create a private project interactively

```fish
new_project
# Prompts: project name → shortcut → visibility → confirm each step
```

### Create a public project with all arguments

```fish
new_project my-public-project mpp public
```

### Debug mode — inspect at each step

```fish
new_project --debug
# Pauses after each step for review
```

### Create with pre-set visibility

```fish
new_project myproject myp private
```

## Notes

- The function is the companion to `delete_project` — it creates all resources that delete_project removes
- Jira project creation requires `acli` and valid API tokens
- Confluence space creation is automatic after Jira project creation
- The shortcut alias is registered live (no need to restart fish)
- Debug mode (`--debug`) is useful for understanding each step
- Git remote URL respects your `gh` protocol setting (SSH or HTTPS)
