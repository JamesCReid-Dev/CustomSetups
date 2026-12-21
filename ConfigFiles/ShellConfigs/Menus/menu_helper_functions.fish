#!/usr/bin/env fish

function title
    if test (count $argv) -gt 0
        set -g CUSTOM_TITLE "$argv"
    else
        set -e CUSTOM_TITLE
    end
end

function fish_title
    if set -q CUSTOM_TITLE
        echo $CUSTOM_TITLE
    else
        # Default Fish behavior: current command + current folder
        echo (status current-command) (prompt_pwd)
    end
end

function new_window
    if test (count $argv) -lt 2
        echo "Usage: new_window <title> <command>"
        return 1
    end

    set -l win_title $argv[1]
    set -l cmd (string join " " $argv[2..-1])

    osascript \
        -e 'on run argv' \
        -e '    set winTitle to item 1 of argv' \
        -e '    set cmdText to item 2 of argv' \
        -e '    tell application "Ghostty"' \
        -e '        activate' \
        -e '        set win to new window' \
        -e '        set term to focused terminal of selected tab of win' \
        -e '        perform action ("set_tab_title:" & winTitle) on term' \
        -e '        delay 0.3' \
        -e '        input text cmdText to term' \
        -e '        send key "enter" to term' \
        -e '    end tell' \
        -e 'end run' \
        -- "$win_title" "$cmd"
end