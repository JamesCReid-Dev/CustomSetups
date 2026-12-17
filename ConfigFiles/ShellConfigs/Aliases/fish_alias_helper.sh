#!/usr/bin/env fish
echo "Running inside Fish version $FISH_VERSION"
if type -q jq
   jq -r 'to_entries[] | "\(.key)\t\(.value)"' ./aliases.json | while read -l -d "\t" key val
      abbr -a $key "$val"
   end
end
