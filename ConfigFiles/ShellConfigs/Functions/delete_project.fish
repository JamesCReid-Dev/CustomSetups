#!/usr/bin/env fish

# ---------------------------------------------------------
#    delete_project.fish — Delete a project and all related
#    interface points (GitHub, Jira, Confluence, aliases).
#
#    Usage:
#      delete_project                          # interactive prompts
#      delete_project <project_name> <shortcut> # non-interactive
#      delete_project --dry-run                # preview only
# ---------------------------------------------------------

source (dirname (status filename))/logger.fish

function delete_project
    clear
    logger info "Starting project deletion..."

    # --- Configuration ---
    set -f base_dir "$HOME/Documents/SW_DEV/Projects"
    set -f alias_file "$base_dir/CustomSetups/ConfigFiles/ShellConfigs/Aliases/command_aliases.json"

    set -f DRY_RUN 0
    if set -q argv[1]; and test "$argv[1]" = "--dry-run"
        set -f DRY_RUN 1
    end

    # Validate prerequisites
    for cmd in gh jq
        if not command -q $cmd
            logger error "Required command '$cmd' is not installed or not in PATH."
            return 1
        end
    end

    if not test -f "$alias_file"
        logger error "Alias file not found at: $alias_file"
        return 1
    end

    if not jq empty "$alias_file" >/dev/null 2>&1
        logger error "Alias file contains invalid JSON. Aborting to prevent corruption."
        return 1
    end

    # ---------------------------------------------------
    #     Step 0.5: Configure acli from secrets file
    # ---------------------------------------------------
    set -f secrets_file (dirname (status filename))/.env.secrets

    if test -f "$secrets_file"
        source "$secrets_file"
    end

    set -f _jira_token ""
    set -f _conf_token ""
    if test -n "$ATLAS_JIRA_API_TOKEN"
        set -f _jira_token "$ATLAS_JIRA_API_TOKEN"
    end
    if test -n "$ATLAS_CONFLUENCE_API_TOKEN"
        set -f _conf_token "$ATLAS_CONFLUENCE_API_TOKEN"
    end

    if test -n "$_jira_token"
        logger debug "Configuring acli Jira auth from secrets file..."
        echo "$_jira_token" | acli jira auth login --site "jamescreiddev-tbs.atlassian.net" --email "jamescreid.dev@gmail.com" --token >/dev/null 2>&1
        if acli jira auth status > /dev/null 2>&1
            logger debug "Jira auth configured successfully."
        else
            logger error "Failed to configure Jira auth from secrets file."
            return 1
        end
    end

    if test -n "$_conf_token"
        logger debug "Configuring acli Confluence auth from secrets file..."
        echo "$_conf_token" | acli confluence auth login --site "jamescreiddev-tbs.atlassian.net" --email "jamescreid.dev@gmail.com" --token >/dev/null 2>&1
        if acli confluence auth status > /dev/null 2>&1
            logger debug "Confluence auth configured successfully."
        else
            logger error "Failed to configure Confluence auth from secrets file."
            return 1
        end
    end

    # ---------------------------------------------------
    #     Step 1: Get project name and shortcut
    # ---------------------------------------------------
    set -f project_name ""
    set -f shortcut_name ""

    if test $DRY_RUN -eq 1
        # Dry-run: prompt for both
        if set -q argv[1]; and test -n "$argv[1]"
            set project_name $argv[1]
        else
            read -P "Enter project name (GitHub repo & folder name): " project_name
            set project_name (string trim -- "$project_name")
            if test -z "$project_name"
                logger error "Project name cannot be empty."
                return 1
            end
        end

        if set -q argv[2]; and test -n "$argv[2]"
            set shortcut_name $argv[2]
        else
            read -P "Enter shortcut name (abbreviation): " shortcut_name
            set shortcut_name (string trim -- "$shortcut_name")
            if test -z "$shortcut_name"
                logger error "Shortcut name cannot be empty."
                return 1
            end
        end
    else
        # Normal mode: args or prompts
        if set -q argv[1]; and test -n "$argv[1]"
            set project_name $argv[1]
        else
            read -P "Enter project name (GitHub repo & folder name): " project_name
            set project_name (string trim -- "$project_name")
            if test -z "$project_name"
                logger error "Project name cannot be empty."
                return 1
            end
        end

        if set -q argv[2]; and test -n "$argv[2]"
            set shortcut_name $argv[2]
        else
            read -P "Enter shortcut name (abbreviation): " shortcut_name
            set shortcut_name (string trim -- "$shortcut_name")
            if test -z "$shortcut_name"
                logger error "Shortcut name cannot be empty."
                return 1
            end
        end
    end

    # Validate shortcut characters
    if not string match -qr '^[a-zA-Z0-9_-]+$' -- "$shortcut_name"
        logger error "Invalid shortcut '$shortcut_name'. Avoid spaces or special characters."
        return 1
    end

    set -f project_dir "$base_dir/$project_name"
    set -f meta_file "$project_dir/.project-meta.json"

    # Resolve GitHub owner
    set -f _gh_owner (gh api user --jq .login 2>/dev/null)
    if test -z "$_gh_owner"
        logger error "GitHub CLI authentication failed or token expired."
        logger info "Run 'gh auth login' to re-authenticate, then try again."
        return 1
    end
    set -f full_repo "$_gh_owner/$project_name"

    # ---------------------------------------------------
    #     Step 2: Read metadata or derive what we can
    # ---------------------------------------------------
    set -f jira_key ""
    set -f confluence_key ""
    set -f github_repo "$full_repo"

    if test -f "$meta_file"
        logger debug "Found metadata file: $meta_file"
        set -f meta_project_name (jq -r '.project_name // empty' "$meta_file" 2>/dev/null)
        set -f meta_shortcut (jq -r '.shortcut_name // empty' "$meta_file" 2>/dev/null)
        set -f meta_github (jq -r '.github_repo // empty' "$meta_file" 2>/dev/null)
        set -f meta_jira (jq -r '.jira_key // empty' "$meta_file" 2>/dev/null)
        set -f meta_confluence (jq -r '.confluence_key // empty' "$meta_file" 2>/dev/null)

        if test -n "$meta_github"
            set github_repo "$meta_github"
        end
        if test -n "$meta_jira"
            set jira_key "$meta_jira"
        end
        if test -n "$meta_confluence"
            set confluence_key "$meta_confluence"
        end

        # Warn if shortcut doesn't match
        if test -n "$meta_shortcut"; and not string match -qi "$shortcut_name" "$meta_shortcut"
            logger warn "Provided shortcut '$shortcut_name' doesn't match stored shortcut '$meta_shortcut'."
        end
    else
        logger warn "No metadata file found at $meta_file"
        logger info "Will derive Jira/Confluence keys from project name."

        # Derive Jira key (same logic as new_project)
        set -f _derived_jira (string upper -- (string sub -l 10 -- "$project_name") | string replace -r '[^A-Z0-9]' '' | string replace -r '^\d' '_' | string sub -l 10)

        # Derive Confluence key (same logic as new_project)
        set -f _derived_confluence (string sub -l 7 -- "$_derived_jira")-DOC

        if test -n "$_derived_jira"
            set jira_key "$_derived_jira"
        end
        if test -n "$_derived_confluence"
            set confluence_key "$_derived_confluence"
        end
    end

    # ---------------------------------------------------
    #     Step 3: Show summary
    # ---------------------------------------------------
    echo ""
    echo "=============================================="
    echo "  Project Deletion Summary"
    echo "=============================================="
    echo ""
    echo "  Project name:    $project_name"
    echo "  Shortcut:        $shortcut_name"
    echo "  Project dir:     $project_dir"
    echo "  GitHub repo:     $github_repo"
    echo "  Jira project:    $jira_key"
    echo "  Confluence space: $confluence_key"
    echo ""

    if test $DRY_RUN -eq 1
        echo "  *** DRY RUN — nothing will be deleted ***"
    else
        echo "  This will PERMANENTLY delete all of the above."
    end
    echo ""

    if not set -q argv[1]; and test "$argv[1]" != "--dry-run"
        read -P "Proceed with deletion? [y/N]: " confirm
        if not string match -qi 'y' -- "$confirm"
            logger info "Deletion aborted by user."
            return 0
        end
    end


    # ---------------------------------------------------
    #     Step 4: Delete resources (reverse order)
    # ---------------------------------------------------
    set -f deleted_count 0
    set -f failed_count 0
    set -f skipped_count 0

    # 4a: Remove local project directory
    logger info "[1/6] Removing local project directory '$project_dir'..."
    if test -d "$project_dir"
        if test $DRY_RUN -eq 1
            logger info "  [DRY-RUN] Would remove: $project_dir"
            set skipped_count (math $skipped_count + 1)
        else
            rm -rf "$project_dir"
            if test $status -eq 0
                logger info "  [DONE] Directory removed."
                set deleted_count (math $deleted_count + 1)
            else
                logger error "  [FAIL] Failed to remove directory."
                set failed_count (math $failed_count + 1)
            end
        end
    else
        logger info "  [SKIP] Directory does not exist."
        set skipped_count (math $skipped_count + 1)
    end

    # 4b: Delete Jira project
    if test -n "$jira_key"
        logger info "[2/6] Deleting Jira project '$jira_key'..."
        if command -q acli
            if acli jira project view --key "$jira_key" > /dev/null 2>&1
                if test $DRY_RUN -eq 1
                    logger info "  [DRY-RUN] Would delete Jira project: $jira_key"
                    set skipped_count (math $skipped_count + 1)
                else
                    if acli jira project delete --key "$jira_key"
                        logger info "  [DONE] Jira project deleted."
                        set deleted_count (math $deleted_count + 1)
                    else
                        logger error "  [FAIL] Failed to delete Jira project."
                        set failed_count (math $failed_count + 1)
                    end
                end
            else
                logger info "  [SKIP] Jira project does not exist."
                set skipped_count (math $skipped_count + 1)
            end
        else
            logger info "  [SKIP] acli not found — skipping Jira deletion."
            set skipped_count (math $skipped_count + 1)
        end
    else
        logger info "[2/6] No Jira key — skipping Jira deletion."
        set skipped_count (math $skipped_count + 1)
    end

    # 4c: Delete Confluence space
    if test -n "$confluence_key"
        logger info "[3/6] Deleting Confluence space '$confluence_key'..."
        if command -q acli
            if acli confluence space view --key "$confluence_key" > /dev/null 2>&1
                if test $DRY_RUN -eq 1
                    logger info "  [DRY-RUN] Would delete Confluence space: $confluence_key"
                    set skipped_count (math $skipped_count + 1)
                else
                    if acli confluence space archive --key "$confluence_key"
                        logger info "  [DONE] Confluence space archived."
                        set deleted_count (math $deleted_count + 1)
                    else
                        logger error "  [FAIL] Failed to delete Confluence space."
                        set failed_count (math $failed_count + 1)
                    end
                end
            else
                logger info "  [SKIP] Confluence space does not exist."
                set skipped_count (math $skipped_count + 1)
            end
        else
            logger info "  [SKIP] acli not found — skipping Confluence deletion."
            set skipped_count (math $skipped_count + 1)
        end
    else
        logger info "[3/6] No Confluence key — skipping Confluence deletion."
        set skipped_count (math $skipped_count + 1)
    end

    # 4d: Delete GitHub repository
    logger info "[4/6] Deleting GitHub repository '$github_repo'..."
    if gh repo view "$github_repo" > /dev/null 2>&1
        if test $DRY_RUN -eq 1
            logger info "  [DRY-RUN] Would delete GitHub repo: $github_repo"
            set skipped_count (math $skipped_count + 1)
        else
            if gh repo delete "$github_repo" --yes
                logger info "  [DONE] GitHub repo deleted."
                set deleted_count (math $deleted_count + 1)
            else
                logger error "  [FAIL] Failed to delete GitHub repo."
                set failed_count (math $failed_count + 1)
            end
        end
    else
        logger info "  [SKIP] GitHub repo does not exist."
        set skipped_count (math $skipped_count + 1)
    end

    # 4e: Remove Fish abbreviation
    logger info "[5/6] Removing Fish abbreviation '$shortcut_name'..."
    if abbr -q -- "$shortcut_name"
        if test $DRY_RUN -eq 1
            logger info "  [DRY-RUN] Would remove abbreviation: $shortcut_name"
            set skipped_count (math $skipped_count + 1)
        else
            abbr -e "$shortcut_name"
            if test $status -eq 0
                logger info "  [DONE] Abbreviation removed."
                set deleted_count (math $deleted_count + 1)
            else
                logger error "  [FAIL] Failed to remove abbreviation."
                set failed_count (math $failed_count + 1)
            end
        end
    else
        logger info "  [SKIP] Abbreviation does not exist."
        set skipped_count (math $skipped_count + 1)
    end

    # 4f: Remove JSON alias entry
    logger info "[6/6] Removing JSON alias entry '$shortcut_name' from $alias_file..."
    if jq -e --arg k "$shortcut_name" 'has($k)' "$alias_file" >/dev/null 2>&1
        if test $DRY_RUN -eq 1
            logger info "  [DRY-RUN] Would remove alias entry: $shortcut_name"
            set skipped_count (math $skipped_count + 1)
        else
            # Backup before modifying
            set -f tmp_json (mktemp)
            jq --arg k "$shortcut_name" 'del(.[$k])' "$alias_file" > "$tmp_json"
            if test $status -eq 0; and jq empty "$tmp_json" >/dev/null 2>&1
                mv "$tmp_json" "$alias_file"
                logger info "  [DONE] Alias entry removed."
                set deleted_count (math $deleted_count + 1)
            else
                rm -f "$tmp_json"
                logger error "  [FAIL] Failed to update alias file."
                set failed_count (math $failed_count + 1)
            end
        end
    else
        logger info "  [SKIP] No alias entry found."
        set skipped_count (math $skipped_count + 1)
    end


    # ---------------------------------------------------
    #     Step 5: Report results
    # ---------------------------------------------------
    echo ""
    echo "=============================================="
    echo "  Deletion Results"
    echo "=============================================="
    if test $DRY_RUN -eq 1
        echo "  (DRY RUN — no changes were made)"
    end
    echo "  Deleted:  $deleted_count"
    echo "  Skipped:  $skipped_count"
    if test $failed_count -gt 0
        echo "  Failed:   $failed_count"
    end
    echo ""

    if test $failed_count -gt 0
        logger warn "Deletion completed with $failed_count failure(s)."
        return 1
    else
        logger info "Project '$project_name' deletion complete."
        return 0
    end
end
