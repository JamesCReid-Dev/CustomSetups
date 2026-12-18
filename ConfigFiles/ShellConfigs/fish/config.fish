


starship init fish | source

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



if false
function startup_menu
    while true
        set choice (gum choose --header "Select an Action" \
            " DalbumX development " \
            "  Start local database" \
            "  Stop local database" \
            "  Start middelware" \
            " SYSTEM & CONTAINERS " \
            "  Start Docker Desktop" \
            "  Check Running Containers" \
            "" \
            "Exit to Shell")

        switch $choice
            case "*" ""
                # Ignore header clicks (or Esc) and re-prompt; remove "" if Esc should exit
                test -z "$choice"; and return
                continue
            case "  Launch Claude Code"
                claude
                break
            case "  Start LM Studio"
                open -a "LM Studio"
                break
            case "  Start Docker Desktop"
                open -a Docker
                break
            case "  Check Running Containers"
                docker ps
                break
            case "Launch default shell"
                newwin "Default shell" "shell"
        end
    end
end

if status is-interactive; and test "$TERMINAL_EMULATOR" != "JetBrains-JediTerm"
    startup_menu
end


gum style \
    --border rounded \
    --border-foreground 212 \
    --padding "0 2" \
    --margin "1 0" \
    "MacBook Pro Dev Environment"

set action (gum choose \
    --cursor=" " \
    --cursor.foreground="86" \
    --selected.foreground="86" \
    "Claude Code" \
    "LM Studio" \
    "IntelliJ IDEA" \
    "Docker Desktop" \
    "Shell")

switch $action
    case "Claude Code"
        title "Claude Code"
        claude

    case "LM Studio"
        title "LM Studio"
        open -a "LM Studio"

    case "IntelliJ IDEA"
        title "IntelliJ"
        open -a "IntelliJ IDEA"

    case "Docker Desktop"
        title "Docker"
        open -a Docker

    case "Shell" ""
        # Pressing Enter on "Shell" or pressing Esc ("") drops cleanly to the prompt
        title "Terminal"
        exit
end
end

function dev_menu
    set -lx CLICOLOR_FORCE 1

    set -l hdr_ai      (gum style --foreground "#f5c2e7" --bold " AI HARNESS TOOLS ")
    set -l sub_model   (gum style --foreground "#a6adc8" --italic "Select AI model:")
    set -l divider_1   (gum style --foreground "#585b70" --margin "1 0 0 0" "")
    set -l hdr_dalbum  (gum style --foreground "#cba6f7" --bold " DALBUM DEVELOPMENT ")
    set -l divider_2   (gum style --foreground "#585b70" --margin "1 0 0 0" "")
    set -l hdr_tools   (gum style --foreground "#94e2d5" --bold " TOOLS ")

    set -l choices (gum choose \
        --no-limit \
        --height=26 \
        --header="x or Tab to toggle, Enter to run:" \
        --header.foreground="#a6adc8" \
        --cursor=" " \
        --cursor.foreground="#1e1e2e" \
        --cursor.background="#f9e2af" \
        --cursor.bold \
        --cursor-prefix="" \
        --unselected-prefix="" \
        --selected-prefix="[x] " \
        --selected.foreground="#1e1e2e" \
        --selected.background="#89b4fa" \
        --selected.bold \
        --item.foreground="#cdd6f4" \
        "$hdr_ai" \
        "$sub_model" \
        "qwen3.8" \
        "qwen4.0" \
        "Start LM Studio" \
        "Start LLama" \
        "$divider_1" \
        "$hdr_dalbum" \
        "Start local dalbum DB" \
        "Start middleware" \
        "Start UI" \
        "Develop middleware" \
        "Develop UI" \
        "Develop App" \
        "$divider_2" \
        "$hdr_tools" \
        "Exit"
    )

    if test (count $choices) -eq 0; or contains "Exit" $choices
        return 0
    end

    for choice in $choices
        set -l clean_choice (string replace -ra '\e\[[0-9;]*m' '' -- "$choice")

        switch "$clean_choice"
            case "qwen3.8"
                echo "Selected model: qwen3.8"
            case "qwen4.0"
                echo "Selected model: qwen4.0"
            case "Start LM Studio"
                open -a "LM Studio"
            case "Start LLama"
                echo "Starting Llama..."
            case "Start local dalbum DB"
                echo "Starting local dalbum DB..."
            case "Start middleware"
                echo "Starting middleware..."
            case "Start UI"
                echo "Starting UI..."
            case "Develop middleware"
                echo "Launching middleware dev mode..."
            case "Develop UI"
                echo "Launching UI dev mode..."
            case "Develop App"
                echo "Launching App dev mode..."
            case "" "**" "Select AI model:"
                continue
        end
    end
end




# At the bottom of ~/.config/fish/config.fish:
if status is-interactive; and not set -q DEV_MENU_SHOWN
    if test -f ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Aliases/fish_alias_helper.sh
       source ~/Documents/CustomSetups/ConfigFiles/ShellConfigs/Aliases/fish_alias_helper.sh
    end
    set -gx DEV_MENU_SHOWN 1
    clear
    dev_menu
end