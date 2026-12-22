#!/usr/bin/env fish

function logger --description "Structured logger with levels, colors, and font styles"
    # Default global log level to INFO (3) if not already set
    # Levels: 0=SILENT, 1=ERROR, 2=WARN, 3=INFO, 4=DEBUG, 5=TRACE
    set -q LOG_LEVEL; or set -g LOG_LEVEL 3

    set -l level_name "INFO "
    set -l level_num 3
    set -l color "cyan"
    set -l style # Empty list (0 elements) instead of ""
    set -l show_timestamp false

    # Parse arguments
    set -l options 'h/help' 't/timestamp' 'c/color=' 's/style='
    argparse $options -- $argv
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
    if test (count $argv) -gt 1
        switch (string lower -- $argv[1])
            case error err
                set level_name "ERROR"
                set level_num 1
                set color "red"
                set style "--bold"
                set argv $argv[2..-1]
            case warn warning
                set level_name "WARN"
                set level_num 2
                set color "yellow"
                set style "--bold"
                set argv $argv[2..-1]
            case info
                set level_name "INFO"
                set level_num 3
                set color "cyan"
                set argv $argv[2..-1]
            case debug dbg
                set level_name "DEBUG"
                set level_num 4
                set color "green"
                set style "--italics"
                set argv $argv[2..-1]
            case trace
                set level_name "TRACE"
                set level_num 5
                set color "brblack"
                set style "--dim"
                set argv $argv[2..-1]
        end
    end

    # Exit early if message level exceeds current LOG_LEVEL threshold
    if test $level_num -gt $LOG_LEVEL
        return 0
    end

    # Apply manual color/style overrides if provided
    if set -q _flag_color
        set color $_flag_color
    end

    if set -q _flag_style
        switch (string lower -- $_flag_style)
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
            case none normal
                set style
        end
    end

    # Build prefix
    set -l prefix ""
    if test "$show_timestamp" = "true"
        set prefix (set_color --dim)(date "+%H:%M:%S")(set_color normal)" "
    end

    # Build color arguments cleanly
    set -l color_args $style $color

    # Print formatted output (send errors/warnings to stderr)
    set -l badge (set_color $color_args)"[$level_name]"(set_color normal)
    set -l body (set_color $color_args)"$argv"(set_color normal)

    if test $level_num -le 2
        echo -e "$prefix$badge $body" >&2
    else
        echo -e "$prefix$badge $body"
    end
end
