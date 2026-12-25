#!/usr/bin/env fish

function new_project --description "Create GitHub repo, local project dir, git setup, and Fish alias"

    clear
    logger info "Starting new project creation..."
    
    # --- Configuration ---
    set -l base_dir "$HOME/Documents/SW_DEV/Projects"
    # Update this path to the exact location of your command_aliases.json
    set -l alias_file "$HOME/Documents/CustomSetups/ConfigFiles/ShellConfigs/Aliases/command_aliases.json"
   

    # --- Step 0: Pre-flight Dependency & Auth Checks ---
    for cmd in gh git jq
        if not command -q $cmd
            logger error "Required command '$cmd' is not installed or not in PATH."
            return 1
        end
    end

    if not gh auth status >/dev/null 2>&1
        logger error "GitHub CLI is not authenticated. Run 'gh auth login' first."
        return 1
    end

    if not test -f "$alias_file"
        logger error "Alias file not found at: $alias_file"
        return 1
    end

    # Validate existing JSON before touching anything
    if not jq empty "$alias_file" >/dev/null 2>&1
        logger error "Existing $alias_file contains invalid JSON. Aborting to prevent corruption."
        return 1
    end

    # --- Step 1: Prompt for Project Name ---
    read -P "Enter project name (GitHub repo & folder name): " project_name
    set project_name (string trim -- "$project_name")

    if test -z "$project_name"
        logger error "Project name cannot be empty."
        return 1
    end

    if not string match -qr '^[a-zA-Z0-9._-]+$' -- "$project_name"
        logger error "Invalid project name '$project_name'. Use only letters, numbers, hyphens, underscores, or dots."
        return 1
    end

    set -l project_dir "$base_dir/$project_name"
    if test -e "$project_dir"
        logger error ERROR "Directory already exists: $project_dir"
        return 1
    end

    # --- Step 2: Prompt for Shortcut Name ---
    read -P "Enter Fish shortcut/abbreviation name (e.g., p4m): " shortcut_name
    set shortcut_name (string trim -- "$shortcut_name")

    if test -z "$shortcut_name"
        logger error "Shortcut name cannot be empty."
        return 1
    end

    if not string match -qr '^[a-zA-Z0-9_-]+$' -- "$shortcut_name"
        logger error "Invalid shortcut '$shortcut_name'. Avoid spaces or special characters."
        return 1
    end

    # Check if shortcut already exists in JSON or as a Fish command/abbr
    if jq -e --arg k "$shortcut_name" 'has($k)' "$alias_file" >/dev/null 2>&1
        logger error "Shortcut '$shortcut_name' already exists in $alias_file."
        return 1
    end

    if abbr -q -- "$shortcut_name"; or command -q -- "$shortcut_name"
        logger warn "'$shortcut_name' already exists as an active abbreviation or system command."
        read -P "Continue anyway? [y/N]: " confirm
        if not string match -qi 'y' -- "$confirm"
            logger info "Aborted by user."
            return 1
        end
    end

    # Optional: Prompt for visibility (defaults to private)
    read -P "Repository visibility? [private/public] (default: private): " visibility
    set visibility (string trim -- (string lower -- "$visibility"))
    if test -z "$visibility"
        set visibility "private"
    end
    if not contains -- "$visibility" private public
        logger error "Visibility must be 'private' or 'public'."
        return 1
    end

    # --- Step 3: Create Repo in GitHub ---
    logger info "Creating $visibility GitHub repository '$project_name'..."
    if not gh repo create "$project_name" "--$visibility"
        logger error "Failed to create GitHub repository '$project_name' (it may already exist on GitHub)."
        return 1
    end

    # Retrieve the exact remote URL (respects your gh protocol: SSH or HTTPS)
    set -l remote_url (gh repo view "$project_name" --json url --jq '.url' 2>/dev/null)
    set -l gh_protocol (gh config get git_protocol 2>/dev/null)
    if test "$gh_protocol" = "ssh"
        set remote_url (gh repo view "$project_name" --json sshUrl --jq '.sshUrl' 2>/dev/null)
    else
        set remote_url "$remote_url.git"
    end

    if test -z "$remote_url"
        logger error "Repo created, but failed to retrieve remote URL from GitHub."
        return 1
    end
    logger debug "Resolved remote URL: $remote_url"

    # --- Step 4: Create Local Project Directory ---
    logger info "Creating local directory: $project_dir"
    if not mkdir -p "$project_dir"
        logger error "Failed to create directory: $project_dir"
        return 1
    end

    # --- Step 5: Update command_aliases.json in Proper Order ---
    logger info "Updating $alias_file with shortcut '$shortcut_name'..."
    set -l backup_file "$alias_file.bak"
    cp "$alias_file" "$backup_file"

    set -l tmp_json (mktemp)
    set -l target_cmd "cd ~/Documents/SW_DEV/Projects/$project_name"

    # Insert right after "_comment_projects" (or at the end if missing) and register live abbr
    jq --arg k "$shortcut_name" --arg v "$target_cmd" '
        to_entries as $entries |
        ($entries | map(.key == "_comment_projects") | index(true)) as $idx |
        if $idx != null then
            ($entries[0:($idx + 1)] + [{"key": $k, "value": $v}] + $entries[($idx + 1):]) | from_entries
        else
            . + {($k): $v}
        end
    ' "$alias_file" > "$tmp_json"

    if test $status -eq 0; and jq empty "$tmp_json" >/dev/null 2>&1
        mv "$tmp_json" "$alias_file"
        rm -f "$backup_file"
        # Immediately register in current Fish session so you don't have to reload
        abbr -a -- "$shortcut_name" "$target_cmd"
        logegr debug "Added '$shortcut_name' -> '$target_cmd' and registered live abbreviation."
    else
        rm -f "$tmp_json"
        mv "$backup_file" "$alias_file"
        logger warn "Failed to update $alias_file; original file restored from backup."
    end

    # --- Step 6: Change Directory to New Project ---
    logegr info "Changing directory to $project_dir"
    if not cd "$project_dir"
        logger error "Failed to cd into $project_dir"
        return 1
    end

    # --- Step 7: Git Init ---
    logger info "Initializing local Git repository (branch: main)..."
    if not git init -b main >/dev/null 2>&1
        # Fallback for older git versions without -b
        git init >/dev/null 2>&1
        git branch -M main >/dev/null 2>&1
    end

    # --- Step 8: Set Remote Repo ---
    logger info "Adding remote origin: $remote_url"
    if not git remote add origin "$remote_url"
        loger error "Failed to set remote origin."
        return 1
    end

    # --- Step 9: Fetch & Checkout GitHub Repo ---
    logger info "Fetching from origin and setting up branch tracking..."
    if not git fetch origin >/dev/null 2>&1
        logger warn "Could not fetch from origin (check network/SSH keys)."
    end

    # Check if the remote repo has any commits (e.g., if a template/README was added)
    if git rev-parse --verify origin/main >/dev/null 2>&1
        git checkout -B main origin/main
        logger info "Checked out existing 'main' branch from origin."
    else
        # Empty remote repo: ensure local 'main' is checked out and ready for first push
        git checkout -B main >/dev/null 2>&1
        logger info "Remote repository is empty. Local 'main' branch is ready (use 'git push -u origin main' after your first commit)."
    end

    logger info "Project '$project_name' is ready! Use '$shortcut_name' anytime to jump here."
end
