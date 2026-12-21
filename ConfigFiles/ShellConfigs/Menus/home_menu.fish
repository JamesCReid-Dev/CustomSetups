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
    "Shell")

switch $action
    
    case "Shell"
        # Pressing Enter on "Shell" or pressing Esc ("") drops cleanly to the prompt
        new_window "JC" "ls"
        #echo "HI"
end