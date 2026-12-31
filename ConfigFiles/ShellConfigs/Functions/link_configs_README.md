# link_configs

Link configuration files from a source directory to their appropriate destination locations on your system.

## Overview

`link_configs` creates symbolic links from a source directory (your CustomSetups ConfigFiles) to the standard configuration locations on your system. It handles multiple configuration types including:

- **Ghostty terminal** configuration
- **Fish shell** configuration (config, functions, aliases, menus)
- **Starship** prompt configuration

## Usage

### Basic Usage

```fish
link_configs ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles
```

### Dry Run (Preview)

See what would be linked without making any changes:

```fish
link_configs --dry-run ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles
# or
link_configs -n ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles
```

### Force Overwrite

Overwrite existing configuration files without prompting:

```fish
link_configs --force ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles
# or
link_configs -f ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles
```

### Combined Options

```fish
link_configs --dry-run --force ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles
```

## Configurations Linked

| Source Path | Destination Path | Type |
|-------------|------------------|------|
| `TerminalConfigs/config.ghostty` | `~/.config/ghostty/config` | File |
| `ShellConfigs/fish/config.fish` | `~/.config/fish/config.fish` | File |
| `ShellConfigs/Functions/` | `~/.config/fish/functions/` | Directory |
| `ShellConfigs/Aliases/command_aliases.json` | `~/.config/fish/command_aliases.json` | File |
| `ShellConfigs/Aliases/fish_alias_helper.fish` | `~/.config/fish/fish_alias_helper.fish` | File |
| `ShellConfigs/Menus/` | `~/.config/fish/menus/` | Directory |
| `Prompts/starship/starship.toml` | `~/.config/starship.toml` | File |

## Behavior

### Smart Linking

The script detects and handles several scenarios:

1. **Already linked**: If the destination is already a symlink pointing to the correct source, it is skipped.
2. **New link**: If the destination does not exist, a new symlink is created.
3. **Conflict**: If the destination exists but is not our symlink:
   - With `--force`: The existing file is overwritten.
   - Without `--force`: You are prompted to confirm overwrite.
   - In `--dry-run` mode: The action is shown without being performed.

### Automatic Directory Creation

Parent directories for destination files are created automatically if they do not exist.

## Output Summary

After linking, you will see a summary like:

```
================================================
  Summary:
  Linked:  1
  Skipped: 6
  Failed:  0
================================================
Setup complete. Restart your terminal or run 'source ~/.config/fish/config.fish' to apply.
```

- **Linked**: Number of items that were newly linked or overwritten
- **Skipped**: Number of items that were already correctly linked
- **Failed**: Number of items that failed to link (non-zero exit code)

## Requirements

- **Fish shell** (tested on fish 3.x)
- **logger.fish** must be in the same directory as `link_configs.fish` (automatically sourced)
- **Standard Unix utilities**: `ln`, `mkdir`, `realpath`, `dirname`, `readlink`

## Notes

- The script uses `ln -sfn` for all symlinks, which atomically replaces any existing file/directory.
- No backup is kept when overwriting with `--force`.
- In non-interactive mode (e.g., scripts, CI), conflicts without `--force` are silently skipped.
- The `logger.fish` dependency provides structured logging with color output. If unavailable, a minimal fallback logger is used.

## Error Handling

The script exits with a non-zero status if:

- No source directory is provided
- The source directory does not exist
- A parent directory for a destination cannot be created
- Any symlink operation fails

## Customization

To add new configuration mappings, edit the `_config_mappings` array in the function (lines 95-102):

```fish
set -a _config_mappings "source_path|~/.config/destination_path|file_or_dir"
```

Format: `source_path|dest_path|type` where `type` is either `file` or `dir`.
