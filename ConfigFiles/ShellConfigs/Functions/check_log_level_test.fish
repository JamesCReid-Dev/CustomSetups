#!/usr/bin/env fish

# check_log_level_test.fish - Comprehensive test suite for check_log_level.fish
# Run with: fish check_log_level_test.fish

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

    cp ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/logger.fish "$_test_functions_dir/"
    cp ~/Documents/SW_DEV/Projects/CustomSetups/ConfigFiles/ShellConfigs/Functions/check_log_level.fish "$_test_functions_dir/"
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
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 3
        check_log_level 2>&1
    " 2>&1)

    assert_contains "Current log level" "$output" "Should display log level"
    assert_eq "0" "$status" "Should exit with code 0"
end

function test_log_level_0_silent
    echo ""
    echo "=== Test: Log level 0 (SILENT) ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 0
        check_log_level 2>&1
    " 2>&1)

    assert_contains "SILENT" "$output" "Level 0 should display SILENT"
end

function test_log_level_1_error
    echo ""
    echo "=== Test: Log level 1 (ERROR) ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 1
        check_log_level 2>&1
    " 2>&1)

    assert_contains "ERROR" "$output" "Level 1 should display ERROR"
end

function test_log_level_2_warn
    echo ""
    echo "=== Test: Log level 2 (WARN) ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 2
        check_log_level 2>&1
    " 2>&1)

    assert_contains "WARN" "$output" "Level 2 should display WARN"
end

function test_log_level_3_info
    echo ""
    echo "=== Test: Log level 3 (INFO) ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 3
        check_log_level 2>&1
    " 2>&1)

    assert_contains "INFO" "$output" "Level 3 should display INFO"
end

function test_log_level_4_debug
    echo ""
    echo "=== Test: Log level 4 (DEBUG) ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 4
        check_log_level 2>&1
    " 2>&1)

    assert_contains "DEBUG" "$output" "Level 4 should display DEBUG"
end

function test_log_level_5_trace
    echo ""
    echo "=== Test: Log level 5 (TRACE) ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 5
        check_log_level 2>&1
    " 2>&1)

    assert_contains "TRACE" "$output" "Level 5 should display TRACE"
end

function test_log_level_unknown
    echo ""
    echo "=== Test: Unknown log level ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 99
        check_log_level 2>&1
    " 2>&1)

    assert_contains "unknown" "$output" "Unknown level should display unknown"
end

function test_output_format
    echo ""
    echo "=== Test: Output format ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 4
        check_log_level 2>&1
    " 2>&1)

    assert_contains "Current log level:" "$output" "Should have correct format"
    assert_not_contains "check_log_level" "$output" "Should not show function name"
end

function test_exit_code
    echo ""
    echo "=== Test: Exit code ==="

    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 3
        check_log_level
    " > /dev/null 2>&1
    set -f exit_code_3 $status

    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 0
        check_log_level
    " > /dev/null 2>&1
    set -f exit_code_0 $status

    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/check_log_level.fish
        set -x LOG_LEVEL 99
        check_log_level
    " > /dev/null 2>&1
    set -f exit_code_99 $status

    assert_eq "0" "$exit_code_3" "Should exit 0 for valid level"
    assert_eq "0" "$exit_code_0" "Should exit 0 for level 0"
    assert_eq "0" "$exit_code_99" "Should exit 0 for unknown level"
end

# ---------------------------------------------------
#     Run all tests
# ---------------------------------------------------
function run_all_tests
    echo "=========================================="
    echo "Running check_log_level tests"
    echo "=========================================="

    setup

    test_no_arguments
    test_log_level_0_silent
    test_log_level_1_error
    test_log_level_2_warn
    test_log_level_3_info
    test_log_level_4_debug
    test_log_level_5_trace
    test_log_level_unknown
    test_output_format
    test_exit_code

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
