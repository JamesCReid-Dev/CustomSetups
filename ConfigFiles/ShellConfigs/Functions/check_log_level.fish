#!/usr/bin/env fish

function check_log_level

    clear
    set -l level_label ""

    switch "$LOG_LEVEL"
        case 0
            set level_label "SILENT"
        case 1
            set level_label "ERROR"
        case 2
            set level_label "WARN"
        case 3
            set level_label "INFO"
        case 4
            set level_label "DEBUG"
        case 5
            set level_label "TRACE"
        case '*'
            set level_label "unknown"
    end

    echo "Current log level: $level_label"

end