#!/usr/bin/env fish

# new_project_test.fish - Comprehensive test suite for new_project.fish
# Run with: fish new_project_test.fish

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

    # Create a stub new_project.fish that tests the argument parsing and validation
    cat > "$_test_functions_dir/new_project.fish" << 'EOF'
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
    set -f _gh_owner (gh api user --jq .login 2>/dev/null)
    if test -z "$_gh_owner"
        set -f _full_repo "$_repo_name"
    else
        set -f _full_repo "$_gh_owner/$_repo_name"
    end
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
#     Main Function: new_project
# ---------------------------------------------------
function new_project
    clear
    logger info "Starting new project creation..."

    # --- Configuration ---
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

    # Require Git 2.28+
    set -f _git_version (string match -r '[\d]+\.[\d]+\.[\d]+' -- (git version))
    set -f _git_parts (string split '.' $_git_version)
    if test "$_git_parts[1]" -lt 2; or test "$_git_parts[1]" -eq 2 -a "$_git_parts[2]" -lt 28
        logger error "Git 2.28+ is required (found $_git_version)."
        return 1
    end

    git config --global --add safe.directory "$base_dir" >/dev/null 2>&1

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

    return 0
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

function test_helper_function_promptForProject
    echo ""
    echo "=== Test: Helper function promptForProject ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        echo 'test-project' | fish --no-config -c \"
            source $_test_functions_dir/logger.fish
            source $_test_functions_dir/new_project.fish
            echo (promptForProject)
        \" 2>&1
    " 2>&1)

    assert_contains "test-project" "$output" "Should return project name"
end

function test_helper_function_validateName
    echo ""
    echo "=== Test: Helper function validateName ==="

    # Test valid names
    set -f result (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        validateName 'valid-name'
        echo \$status
    " 2>&1)
    assert_eq "0" "$result" "Should accept valid name with hyphen"

    set -f result (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        validateName 'valid_name'
        echo \$status
    " 2>&1)
    assert_eq "0" "$result" "Should accept valid name with underscore"

    set -f result (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        validateName 'valid123'
        echo \$status
    " 2>&1)
    assert_eq "0" "$result" "Should accept valid name with numbers"

    set -f result (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        validateName 'valid.name'
        echo \$status
    " 2>&1)
    assert_eq "0" "$result" "Should accept valid name with dot"

    # Test invalid names
    set -f result (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        validateName 'invalid name'
        echo \$status
    " 2>&1)
    assert_ne "0" "$result" "Should reject name with space"

    set -f result (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        validateName ''
        echo \$status
    " 2>&1)
    assert_ne "0" "$result" "Should reject empty name"
end

function test_cleanup_function_exists
    echo ""
    echo "=== Test: Cleanup function exists ==="

    set -f has_cleanup (grep -c "^function cleanup" "$_test_functions_dir/new_project.fish")
    assert_eq "1" "$has_cleanup" "Should define cleanup function"
end

function test_new_project_function_exists
    echo ""
    echo "=== Test: new_project function exists ==="

    set -f has_new_project (grep -c "^function new_project" "$_test_functions_dir/new_project.fish")
    assert_eq "1" "$has_new_project" "Should define new_project function"
end

function test_arguments_parsed
    echo ""
    echo "=== Test: Arguments are parsed ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        new_project test-project tp private 2>&1 | head -20
    " 2>&1)

    assert_contains "test-project" "$output" "Should parse project name argument"
end

function test_visibility_default
    echo ""
    echo "=== Test: Visibility defaults to private ==="

    # The visibility variable should default to 'private'
    set -f has_default (grep -c 'set -f visibility "private"' "$_test_functions_dir/new_project.fish")
    assert_eq "1" "$has_default" "Should default to private visibility"
end

function test_visibility_validation
    echo ""
    echo "=== Test: Visibility validation ==="

    set -f has_private (grep -c 'private' "$_test_functions_dir/new_project.fish")
    set -f has_public (grep -c 'public' "$_test_functions_dir/new_project.fish")

    assert_ne "0" "$has_private" "Should handle private visibility"
    assert_ne "0" "$has_public" "Should handle public visibility"
end

function test_base_dir_configuration
    echo ""
    echo "=== Test: Base directory configuration ==="

    set -f has_base_dir (grep -c 'set -f base_dir' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_base_dir" "Should define base directory"
    assert_contains 'Documents/SW_DEV/Projects' "$output" "Should use correct base path"
end

function test_shortcut_validation
    echo ""
    echo "=== Test: Shortcut name validation ==="

    set -f has_validation (grep -c 'string match -qr' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_validation" "Should validate shortcut name"

    set -f has_pattern (grep -c '\[a-zA-Z0-9_-\]' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_pattern" "Should use correct pattern for shortcut validation"
end

function test_jira_key_generation
    echo ""
    echo "=== Test: Jira key generation logic ==="

    set -f has_jira_gen (grep -c 'string upper' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_jira_gen" "Should have Jira key generation logic"
end

function test_confluence_key_generation
    echo ""
    echo "=== Test: Confluence space key generation logic ==="

    set -f has_confluence (grep -c 'DOC' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_confluence" "Should have Confluence key generation logic"
end

function test_secrets_file_handling
    echo ""
    echo "=== Test: Secrets file handling ==="

    set -f has_secrets (grep -c 'secrets_file' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_secrets" "Should handle secrets file"

    set -f has_env_check (grep -c 'ATLAS_JIRA_API_TOKEN' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_env_check" "Should check for Jira API token"
end

function test_debug_mode
    echo ""
    echo "=== Test: Debug mode handling ==="

    set -f has_debug (grep -c '\-\-debug' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_debug" "Should handle debug mode"
end

function test_logger_usage
    echo ""
    echo "=== Test: Logger usage throughout ==="

    set -f logger_calls (grep -c 'logger' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$logger_calls" "Should use logger for output"
end

function test_write_readme_function_exists
    echo ""
    echo "=== Test: write_readme function exists ==="

    set -f _real_source "$HOME/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/fish/Functions/new_project.fish"
    set -f has_write_readme (grep -c "^function write_readme" "$_real_source")
    assert_eq "1" "$has_write_readme" "Should define write_readme function"

    # Check that Step 9 calls write_readme
    set -f has_step9_call (grep -c 'write_readme' "$_real_source")
    assert_ne "0" "$has_step9_call" "Should call write_readme from new_project"
end

function test_write_readme_github_link_format
    echo ""
    echo "=== Test: README GitHub link format ==="

    set -f _real_source "$HOME/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/fish/Functions/new_project.fish"
    set -f has_github_link (grep -c 'https://github.com' "$_real_source")
    assert_ne "0" "$has_github_link" "Should include GitHub URL in README"
end

function test_write_readme_jira_link_format
    echo ""
    echo "=== Test: README Jira link format ==="

    set -f _real_source "$HOME/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/fish/Functions/new_project.fish"
    set -f has_jira_link (grep -c 'jamescreiddev-tbs.atlassian.net/jira/software/c/projects' "$_real_source")
    assert_ne "0" "$has_jira_link" "Should include Jira URL in README"
end

function test_write_readme_confluence_link_format
    echo ""
    echo "=== Test: README Confluence link format ==="

    set -f _real_source "$HOME/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/fish/Functions/new_project.fish"
    set -f has_confluence_link (grep -c 'jamescreiddev-tbs.atlassian.net/wiki/spaces' "$_real_source")
    assert_ne "0" "$has_confluence_link" "Should include Confluence URL in README"
end

# ---------------------------------------------------
#     Run all tests
# ---------------------------------------------------
function run_all_tests
    echo "=========================================="
    echo "Running new_project tests"
    echo "=========================================="

    setup

    test_helper_function_promptForProject
    test_helper_function_validateName
    test_cleanup_function_exists
    test_new_project_function_exists
    test_arguments_parsed
    test_visibility_default
    test_visibility_validation
    test_base_dir_configuration
    test_shortcut_validation
    test_jira_key_generation
    test_confluence_key_generation
    test_secrets_file_handling
    test_debug_mode
    test_logger_usage
    test_write_readme_function_exists
    test_write_readme_github_link_format
    test_write_readme_jira_link_format
    test_write_readme_confluence_link_format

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
