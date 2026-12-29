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

    read -P "Proceed with cleanup? [y/N]: " _confirm
    if not string match -qi 'y' -- "$_confirm"
        logger info "Cleanup aborted by user."
        return 1
    end

    set -f _repo_name $argv[1]
    set -f _project_dir $argv[2]
    set -f _alias_file $argv[3]
    set -f _shortcut_name $argv[4]

    # Resolve GitHub owner for full repo reference (owner/repo)
    set -f _gh_owner (gh api user --jq .login 2>/dev/null)
    if test -z "$_gh_owner"
        set -f _full_repo "$_repo_name"
    else
        set -f _full_repo "$_gh_owner/$_repo_name"
    end

    # Backing out Step 3: check if github repo has been created, if so delete it
    logger info "[STEP 1/4] GitHub repository cleanup for '$_full_repo'..."
    if gh repo view "$_full_repo" > /dev/null 2>&1
        logger info "  -> Repo exists, deleting..."
        gh repo delete "$_full_repo" --yes
        logger info "[DONE] GitHub repo deleted."
    else
        logger info "[SKIP] GitHub repo does not exist — nothing to clean up."
    end

    if test "$NEW_PROJECT_DEBUG" = 1
        read -n 1 -P "Press Enter to continue..." _dummy
    end

    # Backing out Step 4: remove local project directory
    logger info "[STEP 2/4] Local project directory cleanup for '$_project_dir'..."
    if test -d "$_project_dir"
        logger info "  -> Directory exists, removing..."
        rm -rf "$_project_dir"
        logger info "[DONE] Project directory removed."
    else
        logger info "[SKIP] Project directory does not exist — nothing to clean up."
    end

    if test "$NEW_PROJECT_DEBUG" = 1
        read -n 1 -P "Press Enter to continue..." _dummy
    end

    # Backing out Step 5: remove abbr value if set
    logger info "[STEP 3/4] Fish abbreviation cleanup for '$_shortcut_name'..."
    set -l target_abbr (abbr --show | string match -r "abbr -a -- (\S+) '?<value>'?" | tail -n 1)
    if test -n "$target_abbr"
        logger info "  -> Found active abbr '$target_abbr', removing..."
        abbr -e $target_abbr
        logger info "[DONE] Abbreviation removed."
    else
        logger info "[SKIP] No active abbreviation found — nothing to clean up."
    end

    if test "$NEW_PROJECT_DEBUG" = 1
        read -n 1 -P "Press Enter to continue..." _dummy
    end

    # Backing out Step 5: remove alias from input file
    logger info "[STEP 4/4] JSON alias entry cleanup in '$_alias_file' for key '$_shortcut_name'..."
    if jq -e --arg k "$_shortcut_name" "has(\$k)" "$_alias_file" >/dev/null 2>&1
        logger info "  -> Entry exists, removing..."
        jq --arg k "$_shortcut_name" 'del(.[$k])' "$_alias_file" > "$_alias_file.tmp" && mv "$_alias_file.tmp" "$_alias_file"
        logger info "[DONE] JSON alias entry removed."
    else
        logger info "[SKIP] No JSON alias entry found — nothing to clean up."
    end

    logger info "Cleanup complete."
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
    set -f alias_file "$base_dir/CustomSetups/ConfigFiles/ShellConfigs/Aliases/command_aliases.json"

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

    # Verify gh auth with a real API call (not just checking login state)
    set -f _gh_owner (gh api user --jq .login 2>/dev/null)
    if test -z "$_gh_owner"
        logger error "GitHub CLI authentication failed or token expired."
        logger info "Run 'gh auth login' to re-authenticate, then try again."
        return 1
    else
        logger debug "Authenticated as $_gh_owner."
    end

    if not test -f "$alias_file"
        logger error "Alias file not found at: $alias_file"
        return 1
    else
        logger debug "$alias_file found!"
    end

    # Require Git 2.28+ (git init --branch is available since 2.28)
    set -f _git_version (string match -r '[\d]+\.[\d]+\.[\d]+' -- (git version))
    set -f _git_parts (string split '.' $_git_version)
    if test "$_git_parts[1]" -lt 2; or test "$_git_parts[1]" -eq 2 -a "$_git_parts[2]" -lt 28
        logger error "Git 2.28+ is required (found $_git_version)."
        return 1
    end

    # Mark project directories as safe to avoid "dubious ownership" errors
    git config --global --add safe.directory "$base_dir" >/dev/null 2>&1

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
    set -f visibility "private"
    read -P "Repository visibility? [private/public] ($visibility): " _input
    set _input (string trim -- (string lower -- "$_input"))
    if contains -- "$_input" private public
        set visibility "$_input"
    else if test -z "$_input"
        # keep default
    else
        logger error "Visibility must be 'private' or 'public'."
        return 1
    end


    # -------------------------------------
    #     Step 3: Create Repo in GitHub
    # -------------------------------------
    logger info "Creating $visibility GitHub repository '$_gh_owner/$project_name'..."

    # Check if repo already exists (leftover from a previous failed run)
    set -f _repo_exists 0
    if gh repo view "$_gh_owner/$project_name" > /dev/null 2>&1
        set -f _repo_exists 1
        logger warn "Repository '$_gh_owner/$project_name' already exists on GitHub."
        read -P "Delete and recreate? [y/N]: " _recreate_confirm
        if not string match -qi 'y' -- "$_recreate_confirm"
            logger info "Using existing repository."
        else
            logger info "Deleting existing repository..."
            gh repo delete "$_gh_owner/$project_name" --yes
            set -f _repo_exists 0
        end
    end

    if test "$_repo_exists" -eq 0
        if not gh repo create "$_gh_owner/$project_name" "--$visibility"
            logger error "Failed to create GitHub repository '$project_name'."
            cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name"
            return 1
        else
            logger info "Project repo ('$_gh_owner/$project_name') has been created in GitHub..."
        end
    else
        logger info "Project repo ('$_gh_owner/$project_name') already exists — using it."
    end

    # Small delay to let GitHub propagate the new repo
    sleep 2

    # Retrieve the exact remote URL (respects your gh protocol: SSH or HTTPS)
    set -f remote_url (gh repo view "$_gh_owner/$project_name" --json sshUrl,url \
        --jq '.sshUrl // (.url + ".git")' 2>/dev/null)

    if test -z "$remote_url"
        logger error "Repo created, but failed to retrieve remote URL from GitHub."
        logger error "Owner: '$_gh_owner', Repo: '$project_name'. Check that the repo exists at https://github.com/$_gh_owner/$project_name"
        # Debug: show raw response
        logger debug "Raw gh repo view output:"
        gh repo view "$_gh_owner/$project_name" --json sshUrl,url 2>&1 | head -5
        cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name"
        return 1
    end
    logger debug "Resolved remote URL: $remote_url"


    # ----------------------------------------------
    #     Step 4: Create Local Project Directory
    # ----------------------------------------------
    logger info "Creating local directory: $project_dir"
    if not mkdir -p "$project_dir"
        logger error "Failed to create directory: $project_dir"
        cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name"
        return 1
    else
        logger info "Local project directory ('$project_dir') created."
    end


    # ----------------------------------------------
    #     Step 5: Git Init + Remote + Fetch/Checkout
    # ----------------------------------------------
    logger info "Initializing local Git repository (branch: main)..."
    if not git init -b main >/dev/null 2>&1
        logger error "Failed to initialize Git repository."
        cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name"
        return 1
    end

    logger info "Adding remote origin: $remote_url"
    if not git remote add origin "$remote_url"
        logger error "Failed to set remote origin."
        cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name"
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
        cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name"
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
