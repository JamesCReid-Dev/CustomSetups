# check_log_level

Display the current `LOG_LEVEL` environment variable as a human-readable label.

## Overview

`check_log_level` clears the terminal and shows the current logging level setting, translating numeric values (0–5) into readable names (SILENT through TRACE). This is useful for quickly verifying what log output you're seeing before running other functions that use the logger.

## Usage

```fish
check_log_level
```

No arguments or options — just run the function.

## Log Level Reference

| Numeric Value | Label    | Description                              |
|---------------|----------|------------------------------------------|
| 0             | SILENT   | No output at all                         |
| 1             | ERROR    | Only error messages                      |
| 2             | WARN     | Errors and warnings                      |
| 3             | INFO     | Errors, warnings, and info messages      |
| 4             | DEBUG    | All above plus debug messages            |
| 5             | TRACE    | Maximum verbosity — everything           |
| *             | unknown  | Unrecognized value                       |

## Behavior

- Clears the terminal screen before displaying the result
- Reads the `LOG_LEVEL` environment variable (set globally or locally)
- Displays the result in the format: `Current log level: <LABEL>`
- Returns 0 (success) regardless of the level value

## Example Output

```
Current log level: INFO
```

## Environment Variables

- `LOG_LEVEL` — The numeric log level to display. Must be an integer from 0 to 5.

## Notes

- This function is a companion to `logger.fish` and helps verify logging configuration
- The `LOG_LEVEL` variable is typically set in your fish config (`~/.config/fish/config.fish`)
- A higher numeric value means more verbose output (0 = silent, 5 = most verbose)
