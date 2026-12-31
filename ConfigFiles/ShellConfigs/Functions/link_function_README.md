# link_function

Create a symbolic link for a fish function file in the `~/.config/fish/functions/` directory.

## Overview

`link_function` creates a symlink in your Fish shell functions directory, allowing you to manage function files from a central location while making them available in your shell environment.

## Usage

```fish
link_function <function_name.fish>
```

## Arguments

| Argument | Description | Required |
|----------|-------------|----------|
| `<function_name.fish>` | Name of the fish function file to link | Yes |

## Configuration

### Source Directory

```
/Users/jcreid/Documents/CustomSetups/ConfigFiles/ShellConfigs/Functions
```

### Destination Directory

```
~/.config/fish/functions
```

## Behavior

1. Validates that a function name argument is provided
2. Creates a symbolic link from the source directory to the Fish functions directory
3. Reports success or failure via the logger

### Error Handling

- **No argument**: Shows error message and returns 1
- **Link creation failure**: Shows error message and returns 1
- **Success**: Shows success message and returns 0

## Example

```fish
# Link a function file
link_function my_new_function.fish
# Output: [INFO] Function linked and is ready!
```

## Requirements

- **Fish shell** (tested on fish 3.x)
- **logger.fish** must be in the same directory (automatically sourced)
- Source file must exist in the source directory
- `ln` command must be available

## Notes

- The source directory is hardcoded to `/Users/jcreid/Documents/CustomSetups/ConfigFiles/ShellConfigs/Functions`
- The function uses `ln -s` to create the symlink
- The current directory is restored after linking (`cd -`)
- This function is intended for development — link new functions from your CustomSetups repository
