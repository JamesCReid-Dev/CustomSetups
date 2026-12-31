# load aliases using helper script
if test -f ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/fish/Aliases/fish_alias_helper.fish
    logger info "Loading aliases..."
    source ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/fish/Aliases/fish_alias_helper.fish
end

# At the bottom of ~/.config/fish/config.fish:
#if status is-interactive; and not set -q HOME_MENU_SHOWN
#    set -gx HOME_MENU_SHOWN 1
#    if test -f ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Menus/home_menu.fish
#       source ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Menus/home_menu.fish
#    end
#end

starship init fish | source
# Added by LM Studio CLI tool (lms)
set -gx PATH $PATH /Users/jcreid/.lmstudio/bin
