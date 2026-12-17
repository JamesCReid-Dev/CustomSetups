# If you come from bash you might have to change your $PATH.
export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

. "$HOME/.local/bin/env"

# setup the shell to be "fish"
/opt/homebrew/bin/fish

# setup the prompt to use starship
eval "$(starship init zsh)"

# setup menu for terminal initialization


  CHOICE=$(gum choose \
    --header "Select an action:" \
    --cursor " " \
    --cursor.foreground="212" \
    --selected.foreground="212" \
    "Start Services" \
    "Check Status" \
    "View Logs" \
    "Exit")

  # Handle Ctrl+C or Esc (empty output)
  [[ -z "$CHOICE" ]] && exit 0

  case "$CHOICE" in
    "Start Services")
      echo "Starting services..."
      ;;
    "Check Status")
      echo "All services running."
      ;;
    "View Logs")
      echo "Tailing logs..."
      ;;
    "Exit")
      echo "Goodbye!"
      break
      ;;
  esac


: << 'EOF'
menu() {
  local choice
  choice=$(gum choose \
    "1. Plain vanilla shell" \
    "" \
    "3. Edit .zshrc" \
    "4. Reload Shell" \
    "Exit")

  case "$choice" in
    "1. Plain vanilla shell") echo "starting terminal..." && clear;;
    "2. Check Docker Containers") docker ps ;;
    "3. Edit .zshrc") ${EDITOR:-nano} ~/.zshrc ;;
    "4. Reload Shell") source ~/.zshrc && echo "Reloaded!" ;;
    *) return 0 ;;
  esac
}

menu
EOF

: << 'EOF'
ENV=$(gum choose "dev" "staging" "production")
echo "Deploying to: $ENV"
EOF

: << 'EOF'
# Select up to 3 services (use Space or x to toggle, Enter to confirm)
SERVICES=$(gum choose --limit=3 "api" "worker" "scheduler" "db" "redis")
echo "Starting services:"
echo "$SERVICES"
'EOF'

: << 'EOF'
# Unlimited selection
TOPICS=$(gum choose --no-limit "Read" "Think" "Discard")
'EOF'

: << 'EOF'
ACTION=$(gum choose \
  --header="Select a container action:" \
  --height=5 \
  --cursor=" " \
  --cursor.foreground="212" \
  --selected.foreground="212" \
  "Start" "Stop" "Restart" "Logs" "Inspect" "Remove")
'EOF'



