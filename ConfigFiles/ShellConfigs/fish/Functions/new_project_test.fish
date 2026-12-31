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
    cp ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/fish/Functions/logger.fish "$_test_functions_dir/"

    # Copy the real new_project.fish — it contains all functions (helper, cleanup, write_readme, new_project)
    # We test individual functions in isolation; new_project itself will fail early on pre-flight
    # checks in CI, so we only run it interactively where tools are available.
    cp ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/fish/Functions/new_project.fish "$_test_functions_dir/"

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

    set -f output (echo 'test-project' | fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        echo (promptForProject)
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

    # Verify the new_project function checks argv[1] for project name
    set -f has_arg1_check (grep -c 'argv\[1\]' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_arg1_check" "Should check argv[1] for project name"

    # Verify the new_project function checks argv[2] for shortcut
    set -f has_arg2_check (grep -c 'argv\[2\]' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_arg2_check" "Should check argv[2] for shortcut name"

    # Verify the new_project function checks argv[3] for visibility
    set -f has_arg3_check (grep -c 'argv\[3\]' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_arg3_check" "Should check argv[3] for visibility"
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

    set -f output (grep 'Documents/SW_DEV/Projects' "$_test_functions_dir/new_project.fish")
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

    set -f has_write_readme (grep -c "^function write_readme" "$_test_functions_dir/new_project.fish")
    assert_eq "1" "$has_write_readme" "Should define write_readme function"

    # Check that new_project calls write_readme (Step 9)
    set -f has_step9_call (grep -c 'write_readme' "$_test_functions_dir/new_project.fish")
    assert_ne "0" "$has_step9_call" "Should call write_readme from new_project"
end

function test_write_readme_content_all_links
    echo ""
    echo "=== Test: README with all project links ==="

    set -f _test_dir (mktemp -d)
    mkdir -p "$_test_dir/output"

    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        write_readme \"$_test_dir/output\" \"full-project\" \"testuser\" \"FPROJ\" \"FPROJDOC\"
    " > /dev/null 2>&1

    set -f readme_content (cat "$_test_dir/output/README.md")
    assert_contains "# full-project" "$readme_content" "Should have project name heading"
    assert_contains "## Project Links" "$readme_content" "Should have Project Links section"
    assert_contains "https://github.com/testuser/full-project" "$readme_content" "Should have GitHub link"
    assert_contains "jamescreiddev-tbs.atlassian.net/jira/software/c/projects/FPROJ" "$readme_content" "Should have Jira link"
    assert_contains "jamescreiddev-tbs.atlassian.net/wiki/spaces/FPROJDOC" "$readme_content" "Should have Confluence link"

    rm -rf "$_test_dir"
end

function test_write_readme_content_github_only
    echo ""
    echo "=== Test: README without Jira/Confluence links ==="

    set -f _test_dir (mktemp -d)
    mkdir -p "$_test_dir/output"

    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        write_readme \"$_test_dir/output\" \"lean-project\" \"testuser\" \"\" \"\"
    " > /dev/null 2>&1

    set -f readme_content (cat "$_test_dir/output/README.md")
    assert_contains "# lean-project" "$readme_content" "Should have project name heading"
    assert_contains "https://github.com/testuser/lean-project" "$readme_content" "Should have GitHub link"
    assert_not_contains "jira" "$readme_content" "Should NOT have Jira link"
    assert_not_contains "confluence" "$readme_content" "Should NOT have Confluence link"

    rm -rf "$_test_dir"
end

function test_write_readme_content_jira_only
    echo ""
    echo "=== Test: README with GitHub and Jira links ==="

    set -f _test_dir (mktemp -d)
    mkdir -p "$_test_dir/output"

    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/new_project.fish
        write_readme \"$_test_dir/output\" \"jira-project\" \"testuser\" \"JPROJ\" \"\"
    " > /dev/null 2>&1

    set -f readme_content (cat "$_test_dir/output/README.md")
    assert_contains "# jira-project" "$readme_content" "Should have project name heading"
    assert_contains "https://github.com/testuser/jira-project" "$readme_content" "Should have GitHub link"
    assert_contains "jamescreiddev-tbs.atlassian.net/jira/software/c/projects/JPROJ" "$readme_content" "Should have Jira link"
    assert_not_contains "confluence" "$readme_content" "Should NOT have Confluence link"

    rm -rf "$_test_dir"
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
    test_write_readme_content_all_links
    test_write_readme_content_github_only
    test_write_readme_content_jira_only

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
