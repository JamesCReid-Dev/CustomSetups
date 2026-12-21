function dev_menu
    set -lx CLICOLOR_FORCE 1

    set -l hdr_ai      (gum style --foreground "#cba6f7" --bold "AI HARNESS TOOLS ")
    set -l sub_model   (gum style --foreground "#a6adc8" --italic "Select AI model:")
    set -l divider_1   (gum style --foreground "#585b70" --margin "1 0 0 0" "")
    set -l hdr_dalbum  (gum style --foreground "#cba6f7" --bold "DALBUM DEVELOPMENT")
    set -l divider_2   (gum style --foreground "#585b70" --margin "1 0 0 0" "")
    set -l hdr_tools   (gum style --foreground "#cba6f7" --bold "TOOLS ")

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
        "   qwen3.8" \
        "   qwen4.0" \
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
        "Launch test" \
        "Exit"
    )

    if test (count $choices) -eq 0; or contains "Exit" $choices
        return 0
    end

    for choice in $choices
        set -l clean_choice (string replace -ra '\e\[[0-9;]*m' '' -- "$choice")

        switch "$clean_choice"
            case "   qwen3.8"
                echo "Selected model: qwen3.8"
            case "   qwen4.0"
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
            case "Launch test"
                newwin "TEST" "ls"
            case "Exit"
                echo "starting a new shell"
                newwin "Terminal" "ls"
        end
    end
end