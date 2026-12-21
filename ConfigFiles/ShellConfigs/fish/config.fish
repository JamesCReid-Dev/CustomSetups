# load aliases using helper script
if test -f ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Aliases/fish_alias_helper.fish
    echo "Loading aliases..."
    source ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Aliases/fish_alias_helper.fish
end

# source in menu functions
#if test -f ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Menus/menu_helper_functions.fish
#    source ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Menus/menu_helper_functions.fish
#end

if command -v eza &> /dev/null
    alias ls='eza -lh --group-directories-first --icons=auto'
    alias lsa='ls -a'
    alias lt='eza --tree --level=2 --long --icons --git'
    alias lta='lt -a'
end

# At the bottom of ~/.config/fish/config.fish:
#if status is-interactive; and not set -q HOME_MENU_SHOWN
#    set -gx HOME_MENU_SHOWN 1
#    if test -f ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Menus/home_menu.fish
#       source ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Menus/home_menu.fish
#    end
#end

starship init fish | source