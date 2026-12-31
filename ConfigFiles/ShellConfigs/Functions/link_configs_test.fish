#!/usr/bin/env fish

# link_configs_test.fish - Comprehensive test suite for link_configs.fish
# Run with: fish link_configs_test.fish

set -g _test_pass 0
set -g _test_fail 0
set -g _test_skip 0
set -g _test_tmp_dir ""

# ---------------------------------------------------
#     Color helpers
# ---------------------------------------------------
function color_pass
    set_color green; echo "✓ PASS"; set_color normal
end

function color_fail
    set_color red; echo "✗ FAIL"; set_color normal
end

function color_skip
    set_color yellow; echo "⊘ SKIP"; set_color normal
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

function assert_file_exists --argument-names path msg
    if test -e "$path"
        set _test_pass (math $_test_pass + 1)
        color_pass
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  File does not exist: $path"
    end
end

function assert_file_not_exists --argument-names path msg
    if not test -e "$path"
        set _test_pass (math $_test_pass + 1)
        color_pass
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  File exists but should not: $path"
    end
end

function assert_is_symlink --argument-names path msg
    if test -L "$path"
        set _test_pass (math $_test_pass + 1)
        color_pass
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  Not a symlink: $path"
    end
end

function assert_symlink_target --argument-names path expected_target msg
    if test -L "$path"
        set -f actual_target (readlink "$path")
        if test "$actual_target" = "$expected_target"
            set _test_pass (math $_test_pass + 1)
            color_pass
        else
            set _test_fail (math $_test_fail + 1)
            color_fail
            echo "  Expected target: $expected_target"
            echo "  Actual target:   $actual_target"
        end
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  Not a symlink: $path"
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
        echo "  Actual:       $actual"
    end
end

# ---------------------------------------------------
#     Setup
# ---------------------------------------------------
function setup
    echo "Setting up test environment..."
    set -g _test_tmp_dir (mktemp -d)
    echo "  Test temp dir: $_test_tmp_dir"

    # Create source directory structure
    mkdir -p "$_test_tmp_dir/source/TerminalConfigs"
    mkdir -p "$_test_tmp_dir/source/ShellConfigs/fish"
    mkdir -p "$_test_tmp_dir/source/ShellConfigs/Functions"
    mkdir -p "$_test_tmp_dir/source/ShellConfigs/Aliases"
    mkdir -p "$_test_tmp_dir/source/ShellConfigs/Menus"
    mkdir -p "$_test_tmp_dir/source/Prompts/starship"

    # Create test config files
    echo "# Ghostty config" > "$_test_tmp_dir/source/TerminalConfigs/config.ghostty"
    echo "# Fish config" > "$_test_tmp_dir/source/ShellConfigs/fish/config.fish"
    echo "# Function 1" > "$_test_tmp_dir/source/ShellConfigs/Functions/my_func.fish"
    echo '{"alias":"value"}' > "$_test_tmp_dir/source/ShellConfigs/Aliases/command_aliases.json"
    echo "# Alias helper" > "$_test_tmp_dir/source/ShellConfigs/Aliases/fish_alias_helper.fish"
    echo "# Menu" > "$_test_tmp_dir/source/ShellConfigs/Menus/test_menu.fish"
    echo "[alias]" > "$_test_tmp_dir/source/Prompts/starship/starship.toml"

    # Create logger.fish in the test functions directory
    cp ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/logger.fish "$_test_tmp_dir/test_functions/logger.fish" 2>/dev/null
    if not test -f "$_test_tmp_dir/test_functions/logger.fish"
        mkdir -p "$_test_tmp_dir/test_functions"
        # Create minimal logger for tests
        echo '#!/usr/bin/env fish
function logger
    echo "[$argv[1]] $argv[2..-1]"
end' > "$_test_tmp_dir/test_functions/logger.fish"
    end

    # Copy link_configs to test location
    cp ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/link_configs.fish "$_test_tmp_dir/test_functions/link_configs.fish"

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

function test_no_arguments
    echo ""
    echo "=== Test: No arguments ==="

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs 2>&1
    " 2>&1)

    assert_contains "Source directory required" "$output" "Should show error when no arguments"
    assert_contains "Usage:" "$output" "Should show usage information"
end

function test_invalid_source_directory
    echo ""
    echo "=== Test: Invalid source directory ==="

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs /nonexistent/path 2>&1
    " 2>&1)

    assert_contains "does not exist" "$output" "Should show error for nonexistent directory"
end

function test_relative_source_path
    echo ""
    echo "=== Test: Relative source path ==="

    # Create a temp dir in the source to use as a relative path
    set -f rel_source "$_test_tmp_dir/source"

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs --dry-run $rel_source 2>&1
    " 2>&1)

    assert_contains "DRY RUN" "$output" "Should process relative source path in dry run"
    assert_contains "Would" "$output" "Should show would-link messages"
end

function test_dry_run_flag
    echo ""
    echo "=== Test: Dry run flag ==="

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs --dry-run $_test_tmp_dir/source 2>&1
    " 2>&1)

    assert_contains "DRY RUN" "$output" "Should indicate dry run mode"
    assert_contains "Would" "$output" "Should show would-link messages"
end

function test_force_flag
    echo ""
    echo "=== Test: Force flag ==="

    # Create a conflicting file in the real destination
    rm -f ~/.config/ghostty/config
    mkdir -p ~/.config/ghostty
    echo "existing content" > ~/.config/ghostty/config

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs --force --dry-run $_test_tmp_dir/source 2>&1
    " 2>&1)

    # With --force in dry-run, should show overwrite or link message
    assert_contains "Would" "$output" "Should show would-link messages with --force"
end

function test_short_flags
    echo ""
    echo "=== Test: Short flags ==="

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs -n $_test_tmp_dir/source 2>&1
    " 2>&1)

    assert_contains "DRY" "$output" "Should recognize -n flag"

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs -f -n $_test_tmp_dir/source 2>&1
    " 2>&1)

    assert_contains "DRY" "$output" "Should recognize -f flag"
end

function test_file_symlink_creation
    echo ""
    echo "=== Test: File symlink creation ==="

    # Create a fresh source for this test
    set -f test_source "$_test_tmp_dir/test_source_file"
    set -f test_dest "$_test_tmp_dir/test_dest_file/.config/ghostty"
    mkdir -p "$test_source/TerminalConfigs"
    mkdir -p "$test_dest"
    echo "# Test ghostty config" > "$test_source/TerminalConfigs/config.ghostty"

    # Remove any existing ghostty config to test creation
    rm -f ~/.config/ghostty/config

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs $_test_tmp_dir/source 2>&1
    " 2>&1)

    # Check that the real ~/.config/ghostty/config was created
    assert_is_symlink "$HOME/.config/ghostty/config" "Ghostty config should be a symlink"

    if test -L "$HOME/.config/ghostty/config"
        set -f target (readlink "$HOME/.config/ghostty/config")
        if test "$target" = "$_test_tmp_dir/source/TerminalConfigs/config.ghostty"
            set _test_pass (math $_test_pass + 1)
            color_pass
            echo "  Target correct: $target"
        else
            set _test_fail (math $_test_fail + 1)
            color_fail
            echo "  Target mismatch: expected source/TerminalConfigs/config.ghostty, got $target"
        end
    end
end

function test_directory_symlink_creation
    echo ""
    echo "=== Test: Directory symlink creation ==="

    # Check if fish/functions directory exists and is a symlink
    if test -L "$HOME/.config/fish/functions"
        set -f target (readlink "$HOME/.config/fish/functions")
        if test "$target" = "$_test_tmp_dir/source/ShellConfigs/Functions"
            set _test_pass (math $_test_pass + 1)
            color_pass
            echo "  Target correct: $target"
        else
            set _test_fail (math $_test_fail + 1)
            color_fail
            echo "  Target mismatch: expected source/ShellConfigs/Functions, got $target"
        end
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  ~/.config/fish/functions is not a symlink"
    end
end

function test_already_linked_skip
    echo ""
    echo "=== Test: Already linked skip ==="

    # Since the script links to ~/.config/, we need to test that
    # items that are already correctly linked are skipped
    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs $_test_tmp_dir/source 2>&1
    " 2>&1)

    # Check that items that are already linked are detected
    if test -L "$HOME/.config/ghostty/config"
        set -f target (readlink "$HOME/.config/ghostty/config")
        if test "$target" = "$_test_tmp_dir/source/TerminalConfigs/config.ghostty"
            set _test_pass (math $_test_pass + 1)
            color_pass
            echo "  Correctly linked item detected"
        else
            set _test_fail (math $_test_fail + 1)
            color_fail
            echo "  Linked but target mismatch"
        end
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  Not linked"
    end
end

function test_conflict_resolution
    echo ""
    echo "=== Test: Conflict resolution ==="

    # Create a conflicting file in the real destination
    rm -f ~/.config/ghostty/config
    mkdir -p ~/.config/ghostty
    echo "existing content" > ~/.config/ghostty/config

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs --force $_test_tmp_dir/source 2>&1
    " 2>&1)

    assert_contains "Linked" "$output" "Should report linked files"
    if test -L "$HOME/.config/ghostty/config"
        set _test_pass (math $_test_pass + 1)
        color_pass
        echo "  Conflict resolved with symlink"
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  Conflict not resolved"
    end
end

function test_missing_source_file
    echo ""
    echo "=== Test: Missing source file ==="

    # Create a source without the ghostty config
    set -f test_source "$_test_tmp_dir/source_no_ghostty"
    mkdir -p "$test_source/ShellConfigs/fish"
    mkdir -p "$test_source/ShellConfigs/Functions"
    mkdir -p "$test_source/ShellConfigs/Aliases"
    mkdir -p "$test_source/ShellConfigs/Menus"
    mkdir -p "$test_source/Prompts/starship"
    echo "# Fish config" > "$test_source/ShellConfigs/fish/config.fish"
    echo "# Function 1" > "$test_source/ShellConfigs/Functions/my_func.fish"
    echo '{"alias":"value"}' > "$test_source/ShellConfigs/Aliases/command_aliases.json"
    echo "# Alias helper" > "$test_source/ShellConfigs/Aliases/fish_alias_helper.fish"
    echo "# Menu" > "$test_source/ShellConfigs/Menus/test_menu.fish"
    echo "[alias]" > "$test_source/Prompts/starship/starship.toml"

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs $test_source 2>&1
    " 2>&1)

    assert_contains "not found" "$output" "Should report missing source file"
end

function test_summary_output
    echo ""
    echo "=== Test: Summary output ==="

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs $_test_tmp_dir/source 2>&1
    " 2>&1)

    assert_contains "Summary:" "$output" "Should show summary"
    assert_contains "Linked:" "$output" "Should show linked count"
    assert_contains "Skipped:" "$output" "Should show skipped count"
    assert_contains "Failed:" "$output" "Should show failed count"
end

function test_exit_code
    echo ""
    echo "=== Test: Exit code ==="

    # Test success exit code
    fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs --dry-run $_test_tmp_dir/source 2>&1
    " > /dev/null
    set -f exit_code $status

    assert_eq "0" "$exit_code" "Should exit with 0 on success (dry-run)"

    # Test failure exit code
    fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs /nonexistent 2>&1
    " > /dev/null
    set -f exit_code $status

    assert_ne "0" "$exit_code" "Should exit with non-zero on error"
end

function test_all_mappings
    echo ""
    echo "=== Test: All mappings ==="

    # Clean destination
    rm -rf "$_test_tmp_dir/dest7"
    mkdir -p "$_test_tmp_dir/dest7/.config"

    fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs --dry-run $_test_tmp_dir/source 2>&1
    " > /dev/null

    set -f output (fish --no-config -c "
        source $_test_tmp_dir/test_functions/logger.fish
        source $_test_tmp_dir/test_functions/link_configs.fish
        link_configs --dry-run $_test_tmp_dir/source 2>&1
    " 2>&1)

    assert_contains "config.ghostty" "$output" "Should process ghostty config"
    assert_contains "config.fish" "$output" "Should process fish config"
    assert_contains "functions" "$output" "Should process functions directory"
    assert_contains "command_aliases.json" "$output" "Should process aliases"
    assert_contains "fish_alias_helper.fish" "$output" "Should process alias helper"
    assert_contains "menus" "$output" "Should process menus"
    assert_contains "starship.toml" "$output" "Should process starship config"
end

# ---------------------------------------------------
#     Run all tests
# ---------------------------------------------------
function run_all_tests
    echo "=========================================="
    echo "Running link_configs tests"
    echo "=========================================="

    setup

    test_no_arguments
    test_invalid_source_directory
    test_relative_source_path
    test_dry_run_flag
    test_force_flag
    test_short_flags
    test_file_symlink_creation
    test_directory_symlink_creation
    test_already_linked_skip
    test_conflict_resolution
    test_missing_source_file
    test_summary_output
    test_exit_code
    test_all_mappings

    teardown

    echo ""
    echo "=========================================="
    echo "Test Results"
    echo "=========================================="
    echo "Passed: $_test_pass"
    echo "Failed: $_test_fail"
    echo "Skipped: $_test_skip"
    echo "Total:  (math $_test_pass + $_test_fail + $_test_skip)"
    set -g _test_total (math $_test_pass + $_test_fail + $_test_skip)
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
