# Fish Shell Functions

A collection of Fish shell functions for streamlined development workflow, project management, and LLM integration.

## Functions Overview

| Function | Description |
|----------|-------------|
| [`check_log_level`](./check_log_level.fish) | Display the current LOG_LEVEL environment variable |
| [`delete_project`](./delete_project.fish) | Delete a project and all related interface points |
| [`link_configs`](./link_configs.fish) | Link configuration files to their expected locations |
| [`link_function`](./link_function.fish) | Create a symbolic link for a fish function file |
| [`logger`](./logger.fish) | Structured logger with levels, colors, and font styles |
| [`new_project`](./new_project.fish) | Create a new project with GitHub, Git, aliases, and optional Jira/Confluence |
| [`start_cc_intellij`](./start_cc_intellij.fish) | Start Claude Code with local LM Studio bridge to IntelliJ |
| [`start_lmstudio`](./start_lmstudio.fish) | Start LM Studio and configure environment for local LLM development |
| [`stop_lmstudio`](./stop_lmstudio.fish) | Stop LM Studio and clean up environment variables |

## Categories

### Project Management

- **`new_project`** — Create a new project with GitHub repo, Git init, aliases, and optional Jira/Confluence
- **`delete_project`** — Delete a project and all related interface points
- **`link_configs`** — Link configuration files to their expected locations
- **`link_function`** — Create a symbolic link for a fish function file

### LLM / Claude Code Integration

- **`start_lmstudio`** — Start LM Studio with model loading and environment configuration
- **`stop_lmstudio`** — Stop LM Studio and clean up environment
- **`start_cc_intellij`** — Start Claude Code with local LM Studio bridge to IntelliJ

### Utilities

- **`check_log_level`** — Display the current LOG_LEVEL setting
- **`logger`** — Structured logging with levels, colors, and font styles

## Quick Start

### 1. Install Functions

```fish
# Link all functions from this directory
link_configs
```

### 2. Create a New Project

```fish
# Interactive mode
new_project

# Non-interactive mode
new_project my-project mp private

# Debug mode (pauses at each step)
new_project --debug
```

### 3. Start Local LLM Development

```fish
# Start LM Studio with a model
start_lmstudio llama-3.1-8b

# Start Claude Code with IntelliJ bridge
start_cc_intellij

# When done, clean up
stop_lmstudio
```

### 4. Check Logging

```fish
# View current log level
check_log_level

# Set log level
set -g LOG_LEVEL 4  # DEBUG level
```

## Requirements

### System Dependencies

- **Fish shell** (v3.x+)
- **GitHub CLI** (`gh`) — for repository management
- **Git** (v2.28+) — for version control
- **jq** — for JSON manipulation
- **LM Studio** (`lms`) — for local LLM development
- **nc** (netcat) — for IntelliJ server detection
- **acli** (Atlassian CLI) — optional, for Jira/Confluence management

### Configuration

Set up your secrets file for Atlassian CLI authentication:

```bash
# Create secrets file
mkdir -p ~/.config/fish/Functions
cat > ~/.config/fish/Functions/.env.secrets << 'EOF'
export ATLAS_JIRA_API_TOKEN="your_token"
export ATLAS_CONFLUENCE_API_TOKEN="your_token"
EOF

# Source the secrets
source ~/.config/fish/Functions/.env.secrets
```

## Running Tests

Each function has a corresponding test file. Run tests with:

```fish
# Run a specific function's tests
fish check_log_level_test.fish
fish delete_project_test.fish
fish link_function_test.fish
fish logger_test.fish
fish new_project_test.fish
fish start_cc_intellij_test.fish
fish start_lmstudio_test.fish
fish stop_lmstudio_test.fish
fish link_configs_test.fish

# Run all tests
for test_file in *_test.fish
    echo "Running: $test_file"
    fish "$test_file"
    echo ""
end
```

## Log Levels

| Level | Value | Description |
|-------|-------|-------------|
| SILENT | 0 | No output |
| ERROR | 1 | Errors only |
| WARN | 2 | Errors and warnings |
| INFO | 3 | Errors, warnings, and info (default) |
| DEBUG | 4 | All above plus debug |
| TRACE | 5 | Maximum verbosity |

Set log level with: `set -g LOG_LEVEL 4`

## Project Directory Structure

```
~/Documents/SW_DEV/Projects/
├── .project-meta.json    # Project metadata (created by new_project)
├── myproject/            # Local project directory
│   ├── .git/
│   └── ...
└── ...
```

## Alias Configuration

Project shortcuts are stored in:

```
~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Aliases/command_aliases.json
```

Example entry:
```json
{
    "_comment_projects": "Project shortcuts",
    "myproj": "cd ~/Documents/SW_DEV/Projects/myproject"
}
```

## Documentation

Each function has its own README file with detailed usage instructions:

- [`check_log_level_README.md`](./check_log_level_README.md)
- [`delete_project_README.md`](./delete_project_README.md)
- [`link_configs_README.md`](./link_configs_README.md)
- [`link_function_README.md`](./link_function_README.md)
- [`logger_README.md`](./logger_README.md)
- [`new_project_README.md`](./new_project_README.md)
- [`start_cc_intellij_README.md`](./start_cc_intellij_README.md)
- [`start_lmstudio_README.md`](./start_lmstudio_README.md)
- [`stop_lmstudio_README.md`](./stop_lmstudio_README.md)

## Contributing

1. Create new functions in this directory
2. Create a corresponding `_test.fish` file
3. Create a `_README.md` file with documentation
4. Run tests: `fish my_function_test.fish`
5. Link the function: `link_function my_function.fish`

## License

This collection is provided as-is for personal and team development use.
