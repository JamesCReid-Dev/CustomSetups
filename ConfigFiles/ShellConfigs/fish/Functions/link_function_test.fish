#!/usr/bin/env fish

# link_function_test.fish - Comprehensive test suite for link_function.fish
# Run with: fish link_function_test.fish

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
        color_fail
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

# ---------------------------------------------------
#     Setup
# ---------------------------------------------------
function setup
    echo "Setting up test environment..."
    set -g _test_tmp_dir (mktemp -d)
    set -g _test_functions_dir "$_test_tmp_dir/test_functions"
    mkdir -p "$_test_functions_dir"

    # Create a test function file
    echo 'function test_func
    echo "test"
end' > "$_test_functions_dir/test_func.fish"

    cp ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/logger.fish "$_test_functions_dir/"
    cp ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/link_function.fish "$_test_functions_dir/"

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

function test_no_arguments
    echo ""
    echo "=== Test: No arguments ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/link_function.fish
        link_function 2>&1
    " 2>&1)

    assert_contains "function name not passed" "$output" "Should show error when no argument"
    assert_eq "1" "$status" "Should exit with code 1"
end

function test_invalid_function_name
    echo ""
    echo "=== Test: Invalid function name ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/link_function.fish
        link_function nonexistent_file.fish 2>&1
    " 2>&1)

    # The function will try to create a symlink even if the source doesn't exist
    # So we check if it shows the logger messages
    assert_contains "Starting" "$output" "Should attempt linking"
end

function test_valid_function_name
    echo ""
    echo "=== Test: Valid function name ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/link_function.fish
        link_function test_func.fish 2>&1
    " 2>&1)

    assert_contains "Function linked" "$output" "Should report success"
end

function test_symlink_created
    echo ""
    echo "=== Test: Symlink created ==="

    # Run the function
    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/link_function.fish
        link_function test_func.fish 2>&1
    " > /dev/null

    # Check if the symlink was created
    assert_is_symlink "$HOME/.config/fish/functions/test_func.fish" "Symlink should be created"
end

function test_short_flag
    echo ""
    echo "=== Test: Short flags ==="

    # link_function doesn't have short flags, just verify it handles the function name
    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/link_function.fish
        link_function test_func.fish 2>&1
    " 2>&1)

    assert_contains "ready" "$output" "Should report function is ready"
end

function test_exit_code
    echo ""
    echo "=== Test: Exit code ==="

    # Test success exit code
    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/link_function.fish
        link_function test_func.fish 2>&1
    " > /dev/null 2>&1
    set -f exit_code $status

    assert_eq "0" "$exit_code" "Should exit with 0 on success"

    # Test failure exit code (no argument)
    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/link_function.fish
        link_function 2>&1
    " > /dev/null 2>&1
    set -f exit_code $status

    assert_ne "0" "$exit_code" "Should exit with non-zero on error"
end

function test_logger_used
    echo ""
    echo "=== Test: Logger is used ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/link_function.fish
        link_function test_func.fish 2>&1
    " 2>&1)

    assert_contains "[INFO]" "$output" "Should use logger info messages"
end

# ---------------------------------------------------
#     Run all tests
# ---------------------------------------------------
function run_all_tests
    echo "=========================================="
    echo "Running link_function tests"
    echo "=========================================="

    setup

    test_no_arguments
    test_invalid_function_name
    test_valid_function_name
    test_symlink_created
    test_short_flag
    test_exit_code
    test_logger_used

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
