#!/usr/bin/env fish

if test -f ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/fish/Aliases/command_aliases.json; and type -q jq 
    jq -r 'to_entries[] | select(.key | startswith("_comment") | not) | "\(.key)\t\(.value)"' ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/fish/Aliases/command_aliases.json | while read -l line
        set -l parts (string split -m 1 \t -- "$line")
        logger debug "Setting abbr command for \"$parts[1]\" \"$parts[2]\""
        abbr -a -- "$parts[1]" "$parts[2]"
    end
end
