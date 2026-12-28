#!/usr/bin/env fish

# ---------------------------------------------------------
#    Helper Functions
# ---------------------------------------------------------

function promptForProject
    read -P "Enter project name (GitHub repo & folder name): " _project_name
    if test -z "$_project_name"
        logger error "Project name cannot be empty."
        return 1
    end
    echo (string trim -- "$_project_name")
end

function validateName
    set -f name_to_check $argv[1]
    if not set -q argv[1]; or test -z "$name_to_check"
        logger error "No argument passed for validation."
        return 1
    end
    if not string match -qr '^[a-zA-Z0-9._-]+$' -- "$name_to_check"
        logger error "Invalid name '$name_to_check'. Only alphanumeric characters, dots, underscores and hyphens are allowed."
        return 1
    end
    return 0
end

function cleanup
    # ---------------------------------------------------------
    #    Error handling to back out all changes for restart
    # ---------------------------------------------------------
    logger info "Running cleanup to back out all changes..."

    # Backing out Step 3: check if github repo has been created, if so delete it
    set -f _repo_name $argv[1]
    if gh repo view "$_repo_name" > /dev/null 2>&1
        logger info "Deleting GitHub repo ($_repo_name)"
        gh auth refresh -s delete_repo
        gh repo delete "$_repo_name" --yes
    end

    # Backing out Step 4: remove local project directory
    if test -d "$project_dir"
        logger info "Deleting project directory ($project_dir)"
        rm -rf "$project_dir"
    end

    # Backing out Step 5: remove abbr value if set
    set -l target_abbr (abbr --show | string match -r "abbr -a -- (\S+) '?<value>'?" | tail -n 1)
    logger debug "target abbr: ($target_abbr)"
    if test -n "$target_abbr"
        abbr -e $target_abbr
    end

    # Backing out Step 5: remove alias from input file
    logger debug "Removing alias. alias file ($alias_file)"
    jq --arg k "$shortcut_name" 'del(.[$k])' "$alias_file" > "$alias_file.tmp" && mv "$alias_file.tmp" "$alias_file"

    return 0
end


# ---------------------------------------------------
#     Main Function: new_project
# ---------------------------------------------------
function new_project
    clear
    logger info "Starting new project creation..."

    # --- Configuration ---
    set -f base_dir "$HOME/Documents/SW_DEV/Projects"
    logger debug "base_dir = $base_dir"

    # Update this path to the exact location of your command_aliases.json
    set -f alias_file "$HOME/Documents/CustomSetups/ConfigFiles/ShellConfigs/Aliases/command_aliases.json"

    set -f SUCCESS 0
    set -f ERROR 1


    # ---------------------------------------------------
    #     Step 0: Pre-flight Dependency & Auth Checks
    # ---------------------------------------------------
    for cmd in gh git jq
        if not command -q $cmd
            logger error "Required command '$cmd' is not installed or not in PATH."
            return 1
        end
    end

    if not gh auth status >/dev/null 2>&1
        logger error "GitHub CLI is not authenticated. Run 'gh auth login' first."
        return 1
    else
        logger debug "GitHub CLI is authenticated."
    end

    if not test -f "$alias_file"
        logger error "Alias file not found at: $alias_file"
        return 1
    else
        logger debug "$alias_file found!"
    end

    # Validate existing JSON before touching anything
    if not jq empty "$alias_file" >/dev/null 2>&1
        logger error "Existing $alias_file contains invalid JSON. Aborting to prevent corruption."
        return 1
    else
        logger debug "Alias file is valid JSON."
    end


    # ---------------------------------------
    #     Step 1: Prompt for Project Name
    # ---------------------------------------
    logger debug "arg 1: ->$argv[1]<-"

    if set -q argv[1]; and test -n "$argv[1]"
        set -f project_name $argv[1]
    else
        set -f project_name (promptForProject)
        if test $status -ne 0
            return 1
        end
    end

    logger debug "Project name: $project_name"

    # Validate project name characters
    if not validateName "$project_name"
        return 1
    end

    set -f project_dir "$base_dir/$project_name"
    if test -e "$project_dir"
        logger error "Directory already exists: $project_dir"
        return 1
    end


    # ----------------------------------------
    #     Step 2: Prompt for Shortcut Name
    # ---------------------------------------
    logger debug "arg 2: ->$argv[2]<-"
    if set -q argv[2]; and test -n "$argv[2]"
        set -f shortcut_name $argv[2]
    else
        read -P "Enter shortcut name (abbreviation): " shortcut_name
        set -f shortcut_name (string trim -- "$shortcut_name")

        if test -z "$shortcut_name"
            logger error "Shortcut name cannot be empty."
            return 1
        end
    end

    if not string match -qr '^[a-zA-Z0-9_-]+$' -- "$shortcut_name"
        logger error "Invalid shortcut '$shortcut_name'. Avoid spaces or special characters."
        return 1
    end

    logger debug "Shortcut name: $shortcut_name"

    # Check if shortcut already exists in JSON or as a Fish command/abbr
    if jq -e --arg k "$shortcut_name" 'has($k)' "$alias_file" >/dev/null 2>&1
        logger error "Shortcut '$shortcut_name' already exists in $alias_file."
        return 1
    else
        logger debug "Shortcut '$shortcut_name' is valid."
    end

    if abbr -q -- "$shortcut_name"; or command -q -- "$shortcut_name"
        logger warn "'$shortcut_name' already exists as an active abbreviation or system command."
        read -P "Continue anyway? [y/N]: " confirm
        if not string match -qi 'y' -- "$confirm"
            logger info "Aborted by user."
            return 1
        end
    else
        logger debug "Shortcut '$shortcut_name' is unique and valid."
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


    # -------------------------------------
    #     Step 3: Create Repo in GitHub
    # -------------------------------------
    logger info "Creating $visibility GitHub repository '$project_name'..."
    if not gh repo create "$project_name" "--$visibility"
        logger error "Failed to create GitHub repository '$project_name' (it may already exist on GitHub)."
        cleanup "$project_name"
        return 1
    else
        logger info "Project repo ('$project_name') has been created in GitHub..."
    end


    # Retrieve the exact remote URL (respects your gh protocol: SSH or HTTPS)
    set -f gh_protocol (gh config get git_protocol 2>/dev/null)
    if test "$gh_protocol" = "ssh"
        set -f remote_url (gh repo view "$project_name" --json sshUrl --jq '.sshUrl' 2>/dev/null)
    else
        set -f remote_url (gh repo view "$project_name" --json htmlUrl --jq '.htmlUrl' 2>/dev/null)
        # Convert https://github.com/user/repo to https://github.com/user/repo.git
        if test -n "$remote_url"
            set -f remote_url "$remote_url.git"
        end
    end

    if test -z "$remote_url"
        logger error "Repo created, but failed to retrieve remote URL from GitHub."
        cleanup "$project_name"
        return 1
    end
    logger debug "Resolved remote URL: $remote_url"


    # ----------------------------------------------
    #     Step 4: Create Local Project Directory
    # ----------------------------------------------
    logger info "Creating local directory: $project_dir"
    if not mkdir -p "$project_dir"
        logger error "Failed to create directory: $project_dir"
        cleanup "$project_name"
        return 1
    else
        logger info "Local project directory ('$project_dir') created."
    end


    # ----------------------------------------------
    #     Step 5: Git Init + Remote + Fetch/Checkout
    # ----------------------------------------------
    logger info "Initializing local Git repository (branch: main)..."
    if not git init -b main >/dev/null 2>&1
        # Fallback for older git versions without -b
        git init >/dev/null 2>&1
        git branch -M main >/dev/null 2>&1
    end

    logger info "Adding remote origin: $remote_url"
    if not git remote add origin "$remote_url"
        logger error "Failed to set remote origin."
        cleanup "$project_name"
        return 1
    end

    logger info "Fetching from origin and setting up branch tracking..."
    if not git fetch origin >/dev/null 2>&1
        logger warn "Could not fetch from origin (check network/SSH keys)."
    else
        logger info "Local repo updated and ready..."
        # Check if the remote repo has any commits (e.g., if a template/README was added)
        if git rev-parse --verify origin/main >/dev/null 2>&1
            git checkout -B main origin/main
            logger info "Checked out existing 'main' branch from origin."
        else
            # Empty remote repo: ensure local 'main' is checked out and ready for first push
            git checkout -B main >/dev/null 2>&1
            logger info "Remote repository is empty. Local 'main' branch is ready (use 'git push -u origin main' after your first commit)."
        end
    end


    # -----------------------------------------------------------
    #     Step 6: Update command_aliases.json in Proper Order
    # -----------------------------------------------------------
    logger info "Updating $alias_file with shortcut '$shortcut_name'..."
    set -f backup_file "$alias_file.bak"
    cp "$alias_file" "$backup_file"

    set -f tmp_json (mktemp)
    set -f target_cmd "cd ~/Documents/SW_DEV/Projects/$project_name"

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
        logger debug "Added '$shortcut_name' -> '$target_cmd' and registered live abbreviation."
    else
        rm -f "$tmp_json"
        mv "$backup_file" "$alias_file"
        logger warn "Failed to update $alias_file; original file restored from backup."
        cleanup "$project_name"
        return 1
    end


    # ---------------------------------------------------------
    #     Step 7: Change Directory to New Project
    # ---------------------------------------------------------
    logger info "Changing directory to $project_dir"
    if not cd "$project_dir"
        logger error "Failed to cd into $project_dir"
        return 1
    end

    logger info "Project '$project_name' is ready! Use '$shortcut_name' anytime to jump here."
    logger debug "DONE!"

    return 0
end
