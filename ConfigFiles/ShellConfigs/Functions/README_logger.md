# Fish Shell Logger (`log.fish`)

A lightweight, autoload-ready logger function for the [Fish shell](https://fishshell.com) that supports numeric verbosity levels, ANSI/hex colors, and font styling (bold, italic, underline, dim) via Fish's built-in `set_color` command.

---

## 1. Installation

Save the following code to `~/.config/fish/functions/log.fish`. Fish will automatically load the `log` function whenever you call it.

```fish
function log --description "Structured logger with levels, colors, and font styles"
    # Default global log level to INFO (3) if not already set
    # Levels: 0=SILENT, 1=ERROR, 2=WARN, 3=INFO, 4=DEBUG, 5=TRACE
    set -q LOG_LEVEL; or set -g LOG_LEVEL 3

    set -l level_name "INFO"
    set -l level_num 3
    set -l color "normal"
    set -l style ""
    set -l show_timestamp false

    # Parse arguments
    set -l options 'h/help' 't/timestamp' 'c/color=' 's/style='
    argparse \(options --\)argv
    or return 1

    if set -q _flag_help
        echo "Usage: log [OPTIONS] [LEVEL] MESSAGE..."
        echo "Levels: error, warn, info (default), debug, trace"
        echo "Options:"
        echo "  -t, --timestamp      Include HH:MM:SS timestamp"
        echo "  -c, --color COLOR    Override text color (e.g., red, cyan, ff8800)"
        echo "  -s, --style STYLE    Font style: bold, dim, italics, underline, reverse"
        echo "Environment:"
        echo "  set -g LOG_LEVEL 4   Set verbosity (0=SILENT .. 5=TRACE)"
        return 0
    end

    if set -q _flag_timestamp
        set show_timestamp true
    end

    # Check if the first positional argument is a valid log level
    if test (count \$argv) -gt 1
        switch (string lower -- \$argv[1])
            case error err
                set level_name "ERROR"
                set level_num 1
                set color "red"
                set style "--bold"
                set argv \$argv[2..-1]
            case warn warning
                set level_name "WARN "
                set level_num 2
                set color "yellow"
                set style "--bold"
                set argv \$argv[2..-1]
            case info
                set level_name "INFO "
                set level_num 3
                set color "cyan"
                set argv \$argv[2..-1]
            case debug dbg
                set level_name "DEBUG"
                set level_num 4
                set color "green"
                set style "--italics"
                set argv \$argv[2..-1]
            case trace
                set level_name "TRACE"
                set level_num 5
                set color "brblack"
                set style "--dim"
                set argv \$argv[2..-1]
        end
    end

    # Exit early if message level exceeds current LOG_LEVEL threshold
    if test \(level_num -gt\)LOG_LEVEL
        return 0
    end

    # Apply manual color/style overrides if provided
    if set -q _flag_color
        set color \$_flag_color
    end

    if set -q _flag_style
        switch (string lower -- \$_flag_style)
            case bold
                set style "--bold"
            case dim
                set style "--dim"
            case italic italics
                set style "--italics"
            case underline
                set style "--underline"
            case reverse
                set style "--reverse"
        end
    end

    # Build prefix
    set -l prefix ""
    if test "\$show_timestamp" = "true"
        set prefix (set_color --dim)(date "+%H:%M:%S")(set_color normal)" "
    end

    # Print formatted output (send errors/warnings to stderr)
    set -l badge (set_color \$style \(color)"[\)level_name]"(set_color normal)
    set -l body (set_color \$style \(color)"\)argv"(set_color normal)

    if test \$level_num -le 2
        echo -e "\$prefix\(badge\)body" >&2
    else
        echo -e "\$prefix\(badge\)body"
    end
end
```

---

## 2. Configuration

Control output verbosity by setting the global `LOG_LEVEL` variable in your `~/.config/fish/config.fish` or inside a script:

| `LOG_LEVEL` | Level | Output Behavior | Stream |
| :---: | :--- | :--- | :---: |
| `0` | **SILENT** | Suppresses all log output | — |
| `1` | **ERROR** | Prints `error` messages only | `stderr` |
| `2` | **WARN** | Prints `error` and `warn` messages | `stderr` |
| `3` | **INFO** *(default)* | Prints up to `info` messages | `stdout` |
| `4` | **DEBUG** | Prints up to `debug` messages | `stdout` |
| `5` | **TRACE** | Prints all messages including `trace` | `stdout` |

```fish
# Enable debug-level logging
set -g LOG_LEVEL 4
```

---

## 3. Usage Examples

### Basic Level-Based Logging

```fish
log info "Starting deployment..."
log warn "Disk usage is above 80%"
log error "Failed to connect to database"
log debug "Payload size: 4096 bytes"
log trace "Entering loop iteration 1"
```

### Custom Colors, Font Styles, and Timestamps

Fish's `set_color` supports named colors (`red`, `magenta`, `brblue`), hex codes (`ff5500`), and terminal font attributes (`bold`, `italics`, `underline`, `dim`, `reverse`):

```fish
# Include an HH:MM:SS timestamp
log -t info "Server initialized"

# Custom hex color with underline font style
log -c ff66cc -s underline info "Custom styled notice"

# Bold magenta warning
log -c magenta -s bold warn "Check your configuration file"
```

> **Note:** Whether **italics** or **dim** text renders visually depends on whether your terminal emulator and chosen font family include italic/dim glyphs.
