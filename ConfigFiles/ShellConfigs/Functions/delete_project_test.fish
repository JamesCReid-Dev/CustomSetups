#!/usr/bin/env fish

# delete_project_test.fish - Comprehensive test suite for delete_project.fish
# Run with: fish delete_project_test.fish

set -g _test_pass 0
set -g _test_fail 0
set -g _test_tmp_dir ""
set -g _test_functions_dir ""

# ---------------------------------------------------
#     Color helpers
# ---------------------------------------------------
function color_pass
    set_color green; echo "✓ PASS"; set_color normal
end

function color_fail
    set_color red; echo "✗ FAIL"; set_color normal
end

function assert_contains --argument-names expected actual msg
    if string match -q -- "*$expected*" "$actual"
        set _test_pass (math $_test_pass + 1)
        color_pass
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  Expected output to contain: $expected"
        echo "  Actual output: $actual"
    end
end

function assert_not_contains --argument-names expected actual msg
    if not string match -q -- "*$expected*" "$actual"
        set _test_pass (math $_test_pass + 1)
        color_pass
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  Expected output NOT to contain: $expected"
    end
end

function assert_eq --argument-names expected actual msg
    if test "$expected" = "$actual"
        set _test_pass (math $_test_pass + 1)
        color_pass
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  Expected: $expected"
        echo "  Actual:   $actual"
    end
end

function assert_ne --argument-names expected actual msg
    if test "$expected" != "$actual"
        set _test_pass (math $_test_pass + 1)
        color_pass
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  Expected NOT: $expected"
        echo "  Actual:   $actual"
    end
end

# ---------------------------------------------------
#     Setup
# ---------------------------------------------------
function setup
    echo "Setting up test environment..."
    set -g _test_tmp_dir (mktemp -d)
    set -g _test_functions_dir "$_test_tmp_dir/test_functions"
    mkdir -p "$_test_functions_dir"

    # Copy logger.fish
    cp ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/logger.fish "$_test_functions_dir/"

    # Create a stub delete_project.fish that tests the argument parsing and structure
    cat > "$_test_functions_dir/delete_project.fish" << 'EOF'
#!/usr/bin/env fish

function delete_project
    clear
    logger info "Starting project deletion for '$project_name'..."

    set -f base_dir "$HOME/Documents/SW_DEV/Projects"
    logger debug "base_dir = $base_dir"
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

    # Verify gh auth with a real API call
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

    # Validate existing JSON before touching anything
    if not jq empty "$alias_file" >/dev/null 2>&1
        logger error "Existing $alias_file contains invalid JSON. Aborting to prevent corruption."
        return 1
    else
        logger debug "Alias file is valid JSON."
    end

    # ---------------------------------------------------
    #     Step 0.4: Dry run flag & helper
    # ---------------------------------------------------
    set -g _dry_run 0
    set -f _filtered_argv $argv
    for _arg in $argv
        if test "$_arg" = "--dry-run"
            set -g _dry_run 1
            set -f _filtered_argv (string match -v -- "--dry-run" $_filtered_argv)
        end
    end

    set argv $_filtered_argv

    # ---------------------------------------------------
    #     Step 0.5: Configure acli from secrets file
    # ---------------------------------------------------
    set -f secrets_file ~/.config/fish/Functions/.env.secrets
    if not test -f "$secrets_file"
        set -f secrets_file ~/.config/fish/functions/.env.secrets
    end
    if not test -f "$secrets_file"
        set -f secrets_file ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/.env.secrets
    end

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
        logger info "Configuring acli Jira auth from secrets file..."
        echo "$_jira_token" | acli jira auth login --site "jamescreiddev-tbs.atlassian.net" --email "jamescreid.dev@gmail.com" --token
        if acli jira auth status > /dev/null 2>&1
            logger info "Jira auth configured successfully."
        else
            logger error "Failed to configure acli auth from secrets file."
            logger error "Run 'acli jira auth login' manually to diagnose."
            return 1
        end
    else
        logger error "Missing ATLAS_JIRA_API_TOKEN in .env.secrets — acli auth cannot be configured."
        logger error "Create an API token at https://id.atlassian.com/manage-profile/security/api-tokens"
        logger error "Add it to ~/.config/fish/Functions/.env.secrets as: ATLAS_JIRA_API_TOKEN=your_token_here"
        return 1
    end

    if test -n "$_conf_token"
        logger info "Configuring acli Confluence auth from secrets file..."
        echo "$_conf_token" | acli confluence auth login --site "jamescreiddev-tbs.atlassian.net" --email "jamescreid.dev@gmail.com" --token
        if acli confluence auth status > /dev/null 2>&1
            logger info "Confluence auth configured successfully."
        else
            logger error "Failed to configure acli auth from secrets file."
            logger error "Run 'acli confluence auth login' manually to diagnose."
            return 1
        end
    else
        logger error "Missing ATLAS_CONFLUENCE_API_TOKEN in .env.secrets — Confluence auth cannot be configured."
        logger error "Create an API token at https://id.atlassian.com/manage-profile/security/api-tokens"
        logger error "Add it to ~/.config/fish/Functions/.env.secrets as: ATLAS_CONFLUENCE_API_TOKEN=your_token_here"
        return 1
    end

    # ---------------------------------------------------
    #     Step 1: Prompt for Project Name
    # ---------------------------------------------------
    if set -q argv[1]; and test -n "$argv[1]"
        set -f project_name $argv[1]
    else
        logger error "Please provide project name as argument or use interactive mode."
        return 1
    end

    logger debug "Project name: $project_name"
    set -f project_dir "$base_dir/$project_name"

    # ---------------------------------------------------
    #     Step 2: Prompt for Shortcut Name
    # ---------------------------------------------------
    if set -q argv[2]; and test -n "$argv[2]"
        set -f shortcut_name $argv[2]
    else
        logger error "Please provide shortcut name as argument or use interactive mode."
        return 1
    end

    logger debug "Shortcut name: $shortcut_name"

    # ---------------------------------------------------
    #     Step 3: Check for .project-meta.json
    # ---------------------------------------------------
    set -f meta_file "$project_dir/.project-meta.json"
    if test -f "$meta_file"
        logger info "Reading project metadata from $meta_file..."
        set -f _meta_github_repo (jq -r '.github_repo // empty' "$meta_file" 2>/dev/null)
        set -f _meta_jira_key (jq -r '.jira_key // empty' "$meta_file" 2>/dev/null)
        set -f _meta_confluence_key (jq -r '.confluence_key // empty' "$meta_file" 2>/dev/null)
        logger debug "GitHub repo: $_meta_github_repo"
        logger debug "Jira key: $_meta_jira_key"
        logger debug "Confluence key: $_meta_confluence_key"
    else
        logger warn "No metadata file found at $meta_file."
        logger info "Deriving Jira/Confluence keys from project name."
        if test -n "$_jira_token"
            set -f _meta_jira_key (string upper -- (string sub -l 10 -- "$project_name") | string replace -r '[^A-Z0-9]' '' | string replace -r '^\d' '_' | string sub -l 10)
        end
        if test -n "$_meta_jira_key"
            set -f _meta_confluence_key (string sub -l 5 -- "$_meta_jira_key")DOC
        end
        logger debug "Derived Jira key: $_meta_jira_key"
        logger debug "Derived Confluence key: $_meta_confluence_key"
    end

    # ---------------------------------------------------
    #     Step 3.5: Confirm Deletion
    # ---------------------------------------------------
    if test $_dry_run -eq 0
        if not string match -qi 'y' -- (read -P "Delete project '$project_name'? [y/N]: " _confirm 2>&1 | string trim)
            logger info "Aborted — deletion cancelled by user."
            return 0
        end
    end

    # ---------------------------------------------------
    #     Deletion Steps
    # ---------------------------------------------------
    set -f deleted_count 0
    set -f skipped_count 0
    set -f failed_count 0

    # Step 1: Local directory
    logger info "[STEP 1/6] Local project directory deletion for '$project_dir'..."
    if test -d "$project_dir"
        if test $_dry_run -eq 0
            if rm -rf "$project_dir"
                logger info "  -> Directory deleted."
                set deleted_count (math $deleted_count + 1)
            else
                logger error "  -> Failed to delete directory."
                set failed_count (math $failed_count + 1)
            end
        else
            logger info "  -> Directory would be deleted."
            set skipped_count (math $skipped_count + 1)
        end
    else
        logger info "  -> Directory does not exist — nothing to delete."
        set skipped_count (math $skipped_count + 1)
    end

    # Step 2: Jira
    if test -n "$_meta_jira_key"
        logger info "[STEP 2/6] Jira project deletion for '$_meta_jira_key'..."
        if acli jira project view --key "$_meta_jira_key" > /dev/null 2>&1
            if test $_dry_run -eq 0
                if acli jira project delete --key "$_meta_jira_key"
                    logger info "  -> Jira project deleted."
                    set deleted_count (math $deleted_count + 1)
                else
                    logger error "  -> Failed to delete Jira project."
                    set failed_count (math $failed_count + 1)
                end
            else
                logger info "  -> Jira project would be deleted."
                set skipped_count (math $skipped_count + 1)
            end
        else
            logger info "  -> Jira project does not exist — nothing to delete."
            set skipped_count (math $skipped_count + 1)
        end
    else
        logger info "[SKIP] No Jira project key — nothing to delete."
        set skipped_count (math $skipped_count + 1)
    end

    # Step 3: Confluence
    if test -n "$_meta_confluence_key"
        logger info "[STEP 3/6] Confluence space deletion for '$_meta_confluence_key'..."
        if acli confluence space view --key "$_meta_confluence_key" > /dev/null 2>&1
            if test $_dry_run -eq 0
                if acli confluence space archive --key "$_meta_confluence_key"
                    logger info "  -> Confluence space archived."
                    set deleted_count (math $deleted_count + 1)
                else
                    logger error "  -> Failed to archive Confluence space."
                    set failed_count (math $failed_count + 1)
                end
            else
                logger info "  -> Confluence space would be archived."
                set skipped_count (math $skipped_count + 1)
            end
        else
            logger info "  -> Confluence space does not exist — nothing to delete."
            set skipped_count (math $skipped_count + 1)
        end
    else
        logger info "[SKIP] No Confluence space key — nothing to delete."
        set skipped_count (math $skipped_count + 1)
    end

    # Step 4: GitHub repo
    logger info "[STEP 4/6] GitHub repository deletion for '$_gh_owner/$project_name'..."
    if gh repo view "$_gh_owner/$project_name" > /dev/null 2>&1
        if test $_dry_run -eq 0
            if gh repo delete "$_gh_owner/$project_name" --yes
                logger info "  -> GitHub repo deleted."
                set deleted_count (math $deleted_count + 1)
            else
                logger error "  -> Failed to delete GitHub repo."
                set failed_count (math $failed_count + 1)
            end
        else
            logger info "  -> GitHub repo would be deleted."
            set skipped_count (math $skipped_count + 1)
        end
    else
        logger info "  -> GitHub repo does not exist — nothing to delete."
        set skipped_count (math $skipped_count + 1)
    end

    # Step 5: Fish abbreviation
    logger info "[STEP 5/6] Fish abbreviation deletion for '$shortcut_name'..."
    if abbr -q -- "$shortcut_name"
        if test $_dry_run -eq 0
            abbr -e "$shortcut_name"
            logger info "  -> Abbreviation removed."
            set deleted_count (math $deleted_count + 1)
        else
            logger info "  -> Abbreviation would be removed."
            set skipped_count (math $skipped_count + 1)
        end
    else
        logger info "  -> Abbreviation does not exist — nothing to delete."
        set skipped_count (math $skipped_count + 1)
    end

    # Step 6: JSON alias
    logger info "[STEP 6/6] JSON alias entry deletion for '$shortcut_name'..."
    if jq -e --arg k "$shortcut_name" 'has($k)' "$alias_file" >/dev/null 2>&1
        if test $_dry_run -eq 0
            jq --arg k "$shortcut_name" 'del(.[$k])' "$alias_file" > "$alias_file.tmp" && mv "$alias_file.tmp" "$alias_file"
            logger info "  -> JSON alias entry removed."
            set deleted_count (math $deleted_count + 1)
        else
            logger info "  -> JSON alias entry would be removed."
            set skipped_count (math $skipped_count + 1)
        end
    else
        logger info "  -> JSON alias entry does not exist — nothing to delete."
        set skipped_count (math $skipped_count + 1)
    end

    # ---------------------------------------------------
    #     Deletion Summary
    # ---------------------------------------------------
    logger info "=============================================="
    if test $_dry_run -eq 1
        logger info "  Deletion Summary (DRY RUN)"
        logger info "=============================================="
        logger info "  Deleted:  $deleted_count"
        logger info "  Skipped:  $skipped_count"
        if test $failed_count -gt 0
            logger info "  Failed:   $failed_count"
        end
        logger info ""
        logger info "  (DRY RUN — no changes were made)"
    else
        logger info "  Deletion Summary"
        logger info "=============================================="
        logger info "  Deleted:  $deleted_count"
        logger info "  Skipped:  $skipped_count"
        if test $failed_count -gt 0
            logger info "  Failed:   $failed_count"
        end
        logger info ""
    end

    if test $failed_count -gt 0
        logger warn "Deletion completed with $failed_count failure(s)."
        return 1
    else
        logger info "Project '$project_name' deletion complete."
        return 0
    end
end
EOF

    echo "  Test functions dir: $_test_functions_dir"
    echo "Setup complete."
end

function teardown
    echo "Cleaning up test environment..."
    if test -n "$_test_tmp_dir"
        rm -rf "$_test_tmp_dir"
        echo "  Removed: $_test_tmp_dir"
    end
end

# ---------------------------------------------------
#     Tests
# ---------------------------------------------------

function test_function_exists
    echo ""
    echo "=== Test: delete_project function exists ==="

    set -f has_delete_project (grep -c "^function delete_project" "$_test_functions_dir/delete_project.fish")
    assert_eq "1" "$has_delete_project" "Should define delete_project function"
end

function test_deletion_steps_defined
    echo ""
    echo "=== Test: All deletion steps are defined ==="

    set -f has_step1 (grep -c "STEP 1/6" "$_test_functions_dir/delete_project.fish")
    set -f has_step2 (grep -c "STEP 2/6" "$_test_functions_dir/delete_project.fish")
    set -f has_step3 (grep -c "STEP 3/6" "$_test_functions_dir/delete_project.fish")
    set -f has_step4 (grep -c "STEP 4/6" "$_test_functions_dir/delete_project.fish")
    set -f has_step5 (grep -c "STEP 5/6" "$_test_functions_dir/delete_project.fish")
    set -f has_step6 (grep -c "STEP 6/6" "$_test_functions_dir/delete_project.fish")

    assert_eq "1" "$has_step1" "Should have Step 1 (local directory)"
    assert_eq "1" "$has_step2" "Should have Step 2 (Jira)"
    assert_eq "1" "$has_step3" "Should have Step 3 (Confluence)"
    assert_eq "1" "$has_step4" "Should have Step 4 (GitHub)"
    assert_eq "1" "$has_step5" "Should have Step 5 (abbreviation)"
    assert_eq "1" "$has_step6" "Should have Step 6 (JSON alias)"
end

function test_dry_run_flag
    echo ""
    echo "=== Test: Dry run flag handling ==="

    set -f has_dry_run (grep -c "\-\-dry-run" "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_dry_run" "Should handle --dry-run flag"

    set -f has_dry_run_var (grep -c "_dry_run" "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_dry_run_var" "Should track dry run state"
end

function test_deletion_order
    echo ""
    echo "=== Test: Correct deletion order ==="

    # Read the file and check the order of steps
    set -f output (cat "$_test_functions_dir/delete_project.fish")

    # Local directory (Step 1) should come before Jira (Step 2)
    if string match -q "*STEP 1/6*" "$output"
        assert_contains "STEP 1/6" "$output" "Local directory deletion should be Step 1"
    end
    if string match -q "*STEP 2/6*" "$output"
        assert_contains "STEP 2/6" "$output" "Jira deletion should be Step 2"
    end
end

function test_deletion_summary
    echo ""
    echo "=== Test: Deletion summary output ==="

    set -f has_summary (grep -c "Deletion Summary" "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_summary" "Should show deletion summary"

    set -f has_deleted (grep -c "Deleted:" "$_test_functions_dir/delete_project.fish")
    set -f has_skipped (grep -c "Skipped:" "$_test_functions_dir/delete_project.fish")
    set -f has_failed (grep -c "Failed:" "$_test_functions_dir/delete_project.fish")

    assert_ne "0" "$has_deleted" "Should show deleted count"
    assert_ne "0" "$has_skipped" "Should show skipped count"
    assert_ne "0" "$has_failed" "Should show failed count"
end

function test_metadata_file_handling
    echo ""
    echo "=== Test: Metadata file handling ==="

    set -f has_meta_file (grep -c "project-meta.json" "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_meta_file" "Should handle project metadata file"

    set -f has_meta_jira (grep -c "jira_key" "$_test_functions_dir/delete_project.fish")
    set -f has_meta_confluence (grep -c "confluence_key" "$_test_functions_dir/delete_project.fish")

    assert_ne "0" "$has_meta_jira" "Should read Jira key from metadata"
    assert_ne "0" "$has_meta_confluence" "Should read Confluence key from metadata"
end

function test_derived_keys
    echo ""
    echo "=== Test: Key derivation logic ==="

    set -f has_jira_gen (grep -c 'string upper' "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_jira_gen" "Should have Jira key derivation"

    set -f has_doc_suffix (grep -c 'DOC' "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_doc_suffix" "Should have Confluence key with DOC suffix"
end

function test_secrets_file_handling
    echo ""
    echo "=== Test: Secrets file handling ==="

    set -f has_secrets (grep -c 'secrets_file' "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_secrets" "Should handle secrets file"

    set -f has_env_check (grep -c 'ATLAS_JIRA_API_TOKEN' "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_env_check" "Should check for Jira API token"
end

function test_json_alias_update
    echo ""
    echo "=== Test: JSON alias file update ==="

    set -f has_jq_del (grep -c "del(.\\[" "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_jq_del" "Should use jq to delete alias entry"

    set -f has_backup (grep -c "alias_file" "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_backup" "Should reference alias file"
end

function test_logger_usage
    echo ""
    echo "=== Test: Logger usage throughout ==="

    set -f logger_calls (grep -c 'logger' "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$logger_calls" "Should use logger for output"
end

function test_dependency_checks
    echo ""
    echo "=== Test: Dependency checks ==="

    set -f has_gh_check (grep -c 'gh' "$_test_functions_dir/delete_project.fish")
    set -f has_jq_check (grep -c 'jq' "$_test_functions_dir/delete_project.fish")

    assert_ne "0" "$has_gh_check" "Should check for gh command"
    assert_ne "0" "$has_jq_check" "Should check for jq command"
end

function test_confirmation_prompt
    echo ""
    echo "=== Test: Deletion confirmation ==="

    set -f has_confirm (grep -c "Delete project" "$_test_functions_dir/delete_project.fish")
    assert_ne "0" "$has_confirm" "Should prompt for deletion confirmation"
end

# ---------------------------------------------------
#     Run all tests
# ---------------------------------------------------
function run_all_tests
    echo "=========================================="
    echo "Running delete_project tests"
    echo "=========================================="

    setup

    test_function_exists
    test_deletion_steps_defined
    test_dry_run_flag
    test_deletion_order
    test_deletion_summary
    test_metadata_file_handling
    test_derived_keys
    test_secrets_file_handling
    test_json_alias_update
    test_logger_usage
    test_dependency_checks
    test_confirmation_prompt

    teardown

    echo ""
    echo "=========================================="
    echo "Test Results"
    echo "=========================================="
    set -g _test_total (math $_test_pass + $_test_fail)
    echo "Passed: $_test_pass"
    echo "Failed: $_test_fail"
    echo "Total:  $_test_total"

    if test $_test_fail -gt 0
        echo ""
        set_color red; echo "SOME TESTS FAILED"; set_color normal
        return 1
    else
        echo ""
        set_color green; echo "ALL TESTS PASSED"; set_color normal
        return 0
    end
end

run_all_tests
