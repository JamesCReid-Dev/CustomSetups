#!/usr/bin/env fish
echo "Running inside Fish version $FISH_VERSION"

if test -f ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Aliases/command_aliases.json; and type -q jq 
    jq -r 'to_entries[] | "\(.key)\t\(.value)"' ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Aliases/command_aliases.json | while read -l line
        set -l parts (string split -m 1 \t -- "$line")
        # echo "Setting abbr command for "$parts[1]" "$parts[2]""
        abbr -a -- "$parts[1]" "$parts[2]"
    end
end

