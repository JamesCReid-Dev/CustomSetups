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
    set -f _jira_key $argv[5]
    set -f _confluence_key $argv[6]

    # Resolve GitHub owner for full repo reference (owner/repo)
    set -f _gh_owner (gh api user --jq .login 2>/dev/null)
    if test -z "$_gh_owner"
        set -f _full_repo "$_repo_name"
    else
        set -f _full_repo "$_gh_owner/$_repo_name"
    end

    # Backing out Step 3.5: check if Jira project has been created, if so delete it
    if test -n "$_jira_key"
        logger info "[STEP 1/6] Jira project cleanup for '$_jira_key'..."
        if acli jira project view --key "$_jira_key" > /dev/null 2>&1
            logger info "  -> Project exists, deleting..."
            acli jira project delete --key "$_jira_key"
            logger info "[DONE] Jira project deleted."
        else
            logger info "[SKIP] Jira project does not exist — nothing to clean up."
        end
    else
        logger info "[SKIP] No Jira project key — nothing to clean up."
    end

    # Backing out Step 6.6: check if Confluence space has been created, if so delete it
    if test -n "$_confluence_key"
        logger info "[STEP 2/6] Confluence space cleanup for '$_confluence_key'..."
        if acli confluence space view --key "$_confluence_key" > /dev/null 2>&1
            logger info "  -> Space exists, archiving..."
            acli confluence space archive --key "$_confluence_key"
            logger info "[DONE] Confluence space archived."
        else
            logger info "[SKIP] Confluence space does not exist — nothing to clean up."
        end
    else
        logger info "[SKIP] No Confluence space key — nothing to clean up."
    end

    if test "$NEW_PROJECT_DEBUG" = 1
        read -n 1 -P "Press Enter to continue..." _dummy
    end

    # Backing out Step 3: check if github repo has been created, if so delete it
    logger info "[STEP 3/6] GitHub repository cleanup for '$_full_repo'..."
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
    logger info "[STEP 4/6] Local project directory cleanup for '$_project_dir'..."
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

    # Backing out Step 6: remove abbr value if set
    logger info "[STEP 5/6] Fish abbreviation cleanup for '$_shortcut_name'..."
    if abbr -q -- "$_shortcut_name"
        logger info "  -> Found active abbr '$_shortcut_name', removing..."
        abbr -e "$_shortcut_name"
        logger info "[DONE] Abbreviation removed."
    else
        logger info "[SKIP] No active abbreviation found — nothing to clean up."
    end

    if test "$NEW_PROJECT_DEBUG" = 1
        read -n 1 -P "Press Enter to continue..." _dummy
    end

    # Backing out Step 6: remove alias from input file
    logger info "[STEP 6/6] JSON alias entry cleanup in '$_alias_file' for key '$_shortcut_name'..."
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


# ---------------------------------------------------------
#    README Generation Helper
# ---------------------------------------------------------

function write_readme
    # Generates a README.md for the new project with a Project Links section.
    # Arguments: $1 = project_dir, $2 = project_name, $3 = gh_owner,
    #            $4 = jira_key (optional), $5 = confluence_key (optional)
    set -f _readme_dir $argv[1]
    set -f _readme_name $argv[2]
    set -f _gh_owner $argv[3]
    set -f _jira_key $argv[4]
    set -f _confluence_key $argv[5]

    set -f _readme_url "https://github.com/$_gh_owner/$_readme_name"
    set -f _jira_url ""
    set -f _confluence_url ""

    if test -n "$_jira_key"
        set _jira_url "https://jamescreiddev-tbs.atlassian.net/jira/software/c/projects/$_jira_key"
    end

    if test -n "$_confluence_key"
        set _confluence_url "https://jamescreiddev-tbs.atlassian.net/wiki/spaces/$_confluence_key"
    end

    set -f _readme_file "$_readme_dir/README.md"

    # Write README.md
    printf '%s\n' "# $_readme_name" "" "## Project Links" \
        "- **GitHub Repository:** [$_readme_url]($_readme_url)" > "$_readme_file"
    if test -n "$_jira_url"
        printf '%s\n' "- **Jira Project:** [$_jira_url]($_jira_url)" >> "$_readme_file"
    end
    if test -n "$_confluence_url"
        printf '%s\n' "- **Confluence Space:** [$_confluence_url]($_confluence_url)" >> "$_readme_file"
    end

    logger info "README.md written to $_readme_file."
end

# ---------------------------------------------------
#     Secrets Loader & Validator
# ---------------------------------------------------
# Sources .env.secrets and verifies every value this script depends on is
# actually present. Returns 1 and lists everything that is missing so the
# caller can abort before any processing starts.
function load_secrets
    set -f _secrets_candidates \
        "$HOME/.config/fish/Functions/.env.secrets" \
        "$HOME/.config/fish/functions/.env.secrets"

    # Also look in the CustomSetups repo, which is where the template lives.
    set -f _script_dir (dirname (status --current-filename))
    set _secrets_candidates $_secrets_candidates "$_script_dir/../.env.secrets"
    set _secrets_candidates $_secrets_candidates "$_script_dir/.env.secrets"

    for _candidate in $_secrets_candidates
        if test -f "$_candidate"
            source "$_candidate"
            set -f secrets_file "$_candidate"
            break
        end
    end

    if test -z "$secrets_file"
        logger error "No .env.secrets file found in any expected location."
        logger info "Copy the template and fill in your values:"
        logger info "  cp $_script_dir/../.env.secrets.template \$HOME/.config/fish/Functions/.env.secrets"
        return 1
    end

    logger debug "Loading secrets from $secrets_file"

    set -f _secrets_missing 0

    # Required API key (shared by Jira and Confluence)
    for _var in ATLASSIAN_API_KEY
        if test -z (eval echo \$$_var)
            logger error "Missing required API key: $_var"
            set -f _secrets_missing 1
        end
    end

    # Required Atlassian site and email
    for _var in JIRA_SITE CONFLUENCE_SITE JIRA_EMAIL
        if test -z (eval echo \$$_var)
            logger error "Missing required Atlassian setting: $_var"
            set -f _secrets_missing 1
        end
    end

    # Required project root directories
    for _var in PROD_ROOT_DIR DEV_ROOT_DIR PROJECTS_ROOT_DIR
        if test -z (eval echo \$$_var)
            logger error "Missing required project setting: $_var"
            set -f _secrets_missing 1
        end
    end

    if test $_secrets_missing -eq 1
        logger error "Some required secrets are missing in $secrets_file"
        return 1
    end

    # Leave validation noise behind
    logger debug "All secrets loaded from $secrets_file"
    return 0
end

# ---------------------------------------------------
#     Main Function: new_project
# ---------------------------------------------------
function new_project
    clear

    # ---------------------------------------------------
    #     Step 0: Load and validate secrets
    # ---------------------------------------------------
    # Runs before anything else: the configuration and pre-flight checks below
    # all read values that come from .env.secrets.
    if not load_secrets
        return 1
    end

    logger info "Starting new project creation..."

    # --- Configuration ---
    set -f base_dir "$PROJECTS_ROOT_DIR"
    logger debug "base_dir = $base_dir"

    # command_aliases.json lives inside the CustomSetups repo
    set -f alias_file "$DEV_ROOT_DIR/ConfigFiles/ShellConfigs/Aliases/command_aliases.json"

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


    # ---------------------------------------------------
    #     Step 0.4: Debug flag & helper
    # ---------------------------------------------------
    set -g _debug 0
    set -f _filtered_argv $argv
    for _arg in $argv
        if test "$_arg" = "--debug"
            set -g _debug 1
            set -f _filtered_argv (string match -v -- "--debug" $_filtered_argv)
        end
    end

    function wait_for_user
        if test $_debug -eq 1
            read -P "Press Enter to continue..."
        end
    end

    # Replace $argv with cleaned args so project/shortcut/visibility/parsing works correctly
    set argv $_filtered_argv

    # One API key covers both Jira and Confluence.
    set -f _atlassian_key "$ATLASSIAN_API_KEY"

    if test -n "$_atlassian_key"
        logger info "Configuring acli Jira auth from secrets file..."
        echo "$_atlassian_key" | acli jira auth login --site "$JIRA_SITE" --email "$JIRA_EMAIL" --token
        if acli jira auth status > /dev/null 2>&1
            logger info "Jira auth configured successfully."
        else
            logger error "Failed to configure Jira auth from secrets file."
            logger error "Run 'acli jira auth login' manually to diagnose."
            return 1
        end

        logger info "Configuring acli Confluence auth from secrets file..."
        echo "$_atlassian_key" | acli confluence auth login --site "$CONFLUENCE_SITE" --email "$JIRA_EMAIL" --token
        if acli confluence auth status > /dev/null 2>&1
            logger info "Confluence auth configured successfully."
        else
            logger error "Failed to configure Confluence auth from secrets file."
            logger error "Run 'acli confluence auth login' manually to diagnose."
            return 1
        end
    else
        logger error "Missing ATLASSIAN_API_KEY in .env.secrets — acli auth cannot be configured."
        logger error "Create an API token at https://id.atlassian.com/manage-profile/security/api-tokens"
        logger error "Add it to ~/.config/fish/Functions/.env.secrets as: ATLASSIAN_API_KEY=your_token_here"
        return 1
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
    if set -q argv[3]; and test -n "$argv[3]"
        set _input (string trim -- (string lower -- "$argv[3]"))
        if contains -- "$_input" private public
            set visibility "$_input"
        else
            logger error "Visibility must be 'private' or 'public'."
            return 1
        end
    else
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
            cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "" ""
            return 1
        else
            logger info "Project repo ('$_gh_owner/$project_name') has been created in GitHub..."
        end
    else
        logger info "Project repo ('$_gh_owner/$project_name') already exists — using it."
    end

    logger info "GitHub repository created."
    wait_for_user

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
        cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "" ""
        return 1
    end
    logger debug "Resolved remote URL: $remote_url"


    # ----------------------------------------------
    #     Step 4: Create Local Project Directory
    # ----------------------------------------------
    logger info "Creating local directory: $project_dir"

    if test -d "$project_dir"
        logger warn "Directory '$project_dir' already exists."
        read -P "Delete and recreate? [y/N]: " _recreate_confirm
        if not string match -qi 'y' -- "$_recreate_confirm"
            logger info "Aborted — directory already exists."
            cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" "$_confluence_key"
            return 1
        else
            logger info "Removing existing directory..."
            rm -rf "$project_dir"
        end
    end

    if not mkdir -p "$project_dir"
        logger error "Failed to create directory: $project_dir"
        cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" "$_confluence_key"
        return 1
    else
        logger info "Local project directory ('$project_dir') created."
    end

    read -P "Press Enter to continue..." _break


    # ----------------------------------------------
    #     Step 5: Git Init + Remote + Fetch/Checkout
    # ----------------------------------------------
    logger info "Changing to project directory for git init: $project_dir"
    if not cd "$project_dir"
        logger error "Failed to cd into $project_dir."
        cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "" ""
        return 1
    end

    logger info "Initializing local Git repository (branch: main)..."
    if not git init -b main >/dev/null 2>&1
        logger error "Failed to initialize Git repository."
        cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "" ""
        return 1
    end

    logger info "Adding remote origin: $remote_url"
    if git remote | grep -q origin
        logger warn "Remote 'origin' already exists."
        git remote set-url origin "$remote_url"
        logger info "  -> Updated remote URL."
    else
        if not git remote add origin "$remote_url"
            logger error "Failed to set remote origin."
            cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "" ""
            return 1
        end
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

    logger info "Git repository initialised and remote set."
    read -P "Press Enter to continue..." _break


    # -----------------------------------------------------------
    #     Step 6: Update command_aliases.json in Proper Order
    # -----------------------------------------------------------
    logger info "Updating $alias_file with shortcut '$shortcut_name'..."
    set -f backup_file "$alias_file.bak"
    cp "$alias_file" "$backup_file"

    set -f tmp_json (mktemp)
    set -f target_cmd "cd $PROJECTS_ROOT_DIR/$project_name"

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
        logger info "Added '$shortcut_name' -> '$target_cmd' and registered live abbreviation."
    else
        rm -f "$tmp_json"
        mv "$backup_file" "$alias_file"
        logger warn "Failed to update $alias_file; original file restored from backup."
        cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "" ""
        return 1
    end

    logger info "Aliases updated. Shortcut '$shortcut_name' is active."
    read -P "Press Enter to continue..." _break


    # -----------------------------------------------------------
    #     Step 6.5: Create Jira Project
    # -----------------------------------------------------------
    logger info "Checking if 'acli' is available for Jira project creation..."

    set -f _has_acli 0
    if command -q acli
        set -f _has_acli 1
        logger debug "acli found."
    else
        logger warn "acli (Atlassian CLI) not found — skipping Jira project creation."
        logger info "Install acli from https://developer.atlassian.com/cli/ to auto-create a Jira project."
    end

    set -f _jira_project_key ""
    set -f _jira_project_name ""

    if test $_has_acli -eq 1
        # Generate a Jira-friendly project key (uppercase, max 10 chars)
        set -f _jira_key (string upper -- (string sub -l 10 -- "$project_name") | string replace -r '[^A-Z0-9]' '' | string replace -r '^\d' '_' | string sub -l 10)

        # Prompt for project key (default to generated)
        read -P "Jira project key? [$_jira_key]: " _key_input
        set _key_input (string trim -- "$_key_input")
        if test -n "$_key_input"
            set _jira_key "$_key_input"
        end

        # Validate Jira project key: uppercase letters and digits only, max 10 chars
        if not string match -qr '^[A-Z0-9]{1,10}$' -- "$_jira_key"
            logger error "Invalid Jira project key '$_jira_key'. Must be 1-10 uppercase letters/digits."
            cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" ""
            return 1
        end

        # Prompt for full project name (defaults to repo project name)
        read -P "Jira project name? (default: $project_name): " _name_input
        set _name_input (string trim -- "$_name_input")
        if test -n "$_name_input"
            set _jira_project_name "$_name_input"
        else
            set _jira_project_name "$project_name"
        end

        # Prompt for project lead email (required by acli)
        set -f _gh_email (gh api user --jq '.email // empty' 2>/dev/null)
        read -P "Project lead email? [$_gh_email]: " _lead_email_input
        set _lead_email_input (string trim -- "$_lead_email_input")
        if test -n "$_lead_email_input"
            set _lead_email "$_lead_email_input"
        else if test -n "$_gh_email"
            set _lead_email "$_gh_email"
        end

        if test -z "$_lead_email"
            logger error "Project lead email is required (cannot be empty)."
            cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" ""
            return 1
        end

        # Choose project type
        set -f _project_type "software"
        read -P "Project type? [software/business/service_desk] ($_project_type): " _pt_input
        set _pt_input (string trim -- (string lower -- "$_pt_input"))
        if contains -- "$_pt_input" software business service_desk
            set _project_type "$_pt_input"
        else if test -z "$_pt_input"
            # keep default
        else
            logger error "Project type must be 'software', 'business', or 'service_desk'."
            cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" ""
            return 1
        end

        # Check if project already exists
        logger info "Checking for existing Jira project with key '$_jira_key'..."
        if acli jira project view --key "$_jira_key" > /dev/null 2>&1
            logger warn "Jira project '$_jira_key' ($_jira_project_name) already exists."
            read -P "Use existing project? [y/N]: " _confirm
            if not string match -qi 'y' -- "$_confirm"
                logger info "Aborted — please create a Jira project first or choose a different key."
                cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" ""
                return 1
            else
                logger info "Using existing Jira project '$_jira_key'."
            end
        else
            # Generate JSON for acli --from-json
            logger info "Creating Jira project '$_jira_key' — '$_jira_project_name'..."
            set -f _jira_json (mktemp)
            jq -n \
                --arg k "$_jira_key" \
                --arg n "$_jira_project_name" \
                --arg e "$_lead_email" \
                --arg pt "$_project_type" \
                '{
                    key: $k,
                    name: $n,
                    leadAccountEmail: $e,
                    projectTypeKey: $pt,
                    description: "Project created via new_project script",
                    assigneeType: "PROJECT_LEAD"
                }' > "$_jira_json"

            if not acli jira project create --from-json "$_jira_json"
                logger error "Failed to create Jira project '$_jira_key'."
                rm -f "$_jira_json"
                cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" ""
                return 1
            end
            rm -f "$_jira_json"
            logger info "Jira project '$_jira_key' created successfully."
        end
        read -P "Press Enter to continue..." _break

        # Store for cleanup reference
        set -f _jira_project_key "$_jira_key"
    end


    # -----------------------------------------------------------
    #     Step 6.6: Create Confluence Space
    # -----------------------------------------------------------
    set -f _confluence_key ""

    if test $_has_acli -eq 1
        # Check acli Confluence auth
        set -f _confluence_auth 0
        if acli confluence auth status > /dev/null 2>&1
            set -f _confluence_auth 1
            logger debug "Confluence auth verified via status check."
        else
            logger error "acli not authenticated for Confluence. Run 'acli confluence auth login' then retry."
            cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" ""
            return 1
        end

        if test $_confluence_auth -eq 1
            # Derive Confluence space key from Jira key (append "DOC", max 255 chars, alphanumeric only)
            set -f _conf_key_base (string sub -l 5 -- "$_jira_key")DOC

            # Prompt for space key (default to derived)
            read -P "Confluence space key? [$_conf_key_base]: " _conf_key_input
            set _conf_key_input (string trim -- "$_conf_key_input")
            if test -n "$_conf_key_input"
                set _confluence_key "$_conf_key_input"
            else
                set _confluence_key "$_conf_key_base"
            end

            # Validate Confluence space key: alphanumeric only, max 255 chars
            if not string match -qr '^[A-Za-z0-9]{1,255}$' -- "$_confluence_key"
                logger error "Invalid Confluence space key '$_confluence_key'. Must be 1-255 alphanumeric characters only (no hyphens)."
                cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" "$_confluence_key"
                return 1
            end

            # Use the same project name as Jira (or let user override)
            set -f _conf_space_name "$_jira_project_name"
            read -P "Confluence space name? (default: $_jira_project_name): " _conf_name_input
            set _conf_name_input (string trim -- "$_conf_name_input")
            if test -n "$_conf_name_input"
                set _conf_space_name "$_conf_name_input"
            end

            # Check if space already exists
            logger info "Checking for existing Confluence space with key '$_confluence_key'..."
            if acli confluence space view --key "$_confluence_key" > /dev/null 2>&1
                logger warn "Confluence space '$_confluence_key' ($_conf_space_name) already exists."
                read -P "Use existing space? [y/N]: " _conf_confirm
                if not string match -qi 'y' -- "$_conf_confirm"
                    logger info "Aborted — please create a Confluence space first or choose a different key."
                    cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" "$_confluence_key"
                    return 1
                else
                    logger info "Using existing Confluence space '$_confluence_key'."
                end
            else
                logger info "Creating Confluence space '$_confluence_key' — '$_conf_space_name'..."
                if not acli confluence space create --key "$_confluence_key" --name "$_conf_space_name"
                    logger error "Failed to create Confluence space '$_confluence_key'."
                    cleanup "$project_name" "$project_dir" "$alias_file" "$shortcut_name" "$_jira_key" "$_confluence_key"
                    return 1
                else
                    logger info "Confluence space '$_confluence_key' created successfully."
                end
            end
            read -P "Press Enter to continue..." _break
        end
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
    read -P "Press Enter to continue..." _break


    # -----------------------------------------------------------
    #     Step 8: Write Project Metadata
    # -----------------------------------------------------------
    logger info "Writing project metadata to $project_dir/.project-meta.json..."
    set -f meta_file "$project_dir/.project-meta.json"
    set -f _created_at (date -u +"%Y-%m-%dT%H:%M:%SZ")
    set -f _meta_jira_key ""
    set -f _meta_confluence_key ""

    if test -n "$_jira_key"
        set _meta_jira_key "$_jira_key"
        set _meta_confluence_key (string sub -l 5 -- "$_jira_key")DOC
    end

    jq -n \
        --arg pn "$project_name" \
        --arg sn "$shortcut_name" \
        --arg gr "$_gh_owner/$project_name" \
        --arg jk "$_meta_jira_key" \
        --arg ck "$_meta_confluence_key" \
        --arg ca "$_created_at" \
        '{
            project_name: $pn,
            shortcut_name: $sn,
            github_repo: $gr,
            jira_key: $jk,
            confluence_key: $ck,
            created_at: $ca
        }' > "$meta_file" 2>/dev/null

    if test $status -eq 0
        logger info "Metadata file written successfully."
    else
        logger warn "Failed to write metadata file."
    end
    read -P "Press Enter to continue..." _break


    # -----------------------------------------------------------
    #     Step 9: Write README.md with Project Links
    # -----------------------------------------------------------
    logger info "Writing README.md with project links to $project_dir..."
    write_readme "$project_dir" "$project_name" "$_gh_owner" "$_meta_jira_key" "$_meta_confluence_key"
    read -P "Press Enter to continue..." _break

    logger debug "DONE!"

    return 0
end
