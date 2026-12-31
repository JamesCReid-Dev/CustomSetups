#!/usr/bin/env fish

# logger_test.fish - Comprehensive test suite for logger.fish
# Run with: fish logger_test.fish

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
        set -x LOG_LEVEL 3
        logger 2>&1
    " 2>&1)

    assert_contains "INFO" "$output" "Should show INFO level by default"
end

function test_error_level
    echo ""
    echo "=== Test: Error level ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger error Error message 2>&1
    " 2>&1)

    assert_contains "ERROR" "$output" "Should show ERROR level"
    assert_contains "Error message" "$output" "Should show message"
end

function test_warn_level
    echo ""
    echo "=== Test: Warn level ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger warn Warning message 2>&1
    " 2>&1)

    assert_contains "WARN" "$output" "Should show WARN level"
    assert_contains "Warning message" "$output" "Should show message"
end

function test_info_level
    echo ""
    echo "=== Test: Info level ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger info Info message 2>&1
    " 2>&1)

    assert_contains "INFO" "$output" "Should show INFO level"
    assert_contains "Info message" "$output" "Should show message"
end

function test_debug_level
    echo ""
    echo "=== Test: Debug level ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger debug Debug message 2>&1
    " 2>&1)

    assert_contains "DEBUG" "$output" "Should show DEBUG level"
    assert_contains "Debug message" "$output" "Should show message"
end

function test_trace_level
    echo ""
    echo "=== Test: Trace level ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger trace Trace message 2>&1
    " 2>&1)

    assert_contains "TRACE" "$output" "Should show TRACE level"
    assert_contains "Trace message" "$output" "Should show message"
end

function test_error_shortcut
    echo ""
    echo "=== Test: Error shortcut (err) ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger err Error shortcut 2>&1
    " 2>&1)

    assert_contains "ERROR" "$output" "Should show ERROR for 'err'"
end

function test_warn_shortcut
    echo ""
    echo "=== Test: Warn shortcut (warning) ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger warning Warning shortcut 2>&1
    " 2>&1)

    assert_contains "WARN" "$output" "Should show WARN for 'warning'"
end

function test_debug_shortcut
    echo ""
    echo "=== Test: Debug shortcut (dbg) ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger dbg Debug shortcut 2>&1
    " 2>&1)

    assert_contains "DEBUG" "$output" "Should show DEBUG for 'dbg'"
end

function test_log_level_filtering
    echo ""
    echo "=== Test: Log level filtering ==="

    # Set LOG_LEVEL to WARN (2), only WARN and above should appear
    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 2
        logger info Info should not show 2>&1
        logger warn Warn should show 2>&1
        logger error Error should show 2>&1
    " 2>&1)

    assert_not_contains "INFO" "$output" "INFO should be filtered out"
    assert_contains "WARN" "$output" "WARN should be shown"
    assert_contains "ERROR" "$output" "ERROR should be shown"
end

function test_log_level_silent
    echo ""
    echo "=== Test: Silent level ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 0
        logger info Info should not show 2>&1
        logger error Error should not show 2>&1
    " 2>&1)

    assert_not_contains "INFO" "$output" "Should not show any output"
    assert_not_contains "ERROR" "$output" "Should not show any output"
end

function test_timestamp_flag
    echo ""
    echo "=== Test: Timestamp flag ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger -t Info with timestamp 2>&1
    " 2>&1)

    # Check for timestamp pattern (HH:MM:SS)
    if string match -qr '^\d{2}:\d{2}:\d{2}' -- "$output"
        set _test_pass (math $_test_pass + 1)
        color_pass
        echo "  Timestamp found in output"
    else
        set _test_fail (math $_test_fail + 1)
        color_fail
        echo "  Expected timestamp in output: $output"
    end
end

function test_color_flag
    echo ""
    echo "=== Test: Color flag ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger -c red Custom color message 2>&1
    " 2>&1)

    assert_contains "Custom color message" "$output" "Should show message with custom color"
end

function test_style_flag
    echo ""
    echo "=== Test: Style flag ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger -s bold Bold style message 2>&1
    " 2>&1)

    assert_contains "Bold style message" "$output" "Should show message with bold style"
end

function test_help_flag
    echo ""
    echo "=== Test: Help flag ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        logger -h 2>&1
    " 2>&1)

    assert_contains "Usage:" "$output" "Should show usage information"
    assert_contains "Levels:" "$output" "Should show level descriptions"
    assert_contains "Options:" "$output" "Should show options"
end

function test_stderr_for_errors
    echo ""
    echo "=== Test: Errors go to stderr ==="

    set -f stdout_output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger error Error to stderr 2>/dev/null
    " 2>&1)

    set -f stderr_output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger info Info to stdout 2>&1 >/dev/null
    " 2>&1)

    assert_not_contains "Error to stderr" "$stdout_output" "Error should go to stderr, not stdout"
    assert_contains "INFO" "$stderr_output" "Info should go to stdout"
end

function test_exit_code
    echo ""
    echo "=== Test: Exit code ==="

    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger info Test message
    " > /dev/null 2>&1
    set -f exit_code $status

    assert_eq "0" "$exit_code" "Should exit with 0 on success"

    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        logger -h > /dev/null
    " > /dev/null 2>&1
    set -f exit_code $status

    assert_eq "0" "$exit_code" "Should exit with 0 for help"
end

function test_default_log_level
    echo ""
    echo "=== Test: Default log level ==="

    # When LOG_LEVEL is not set, it should default to 3 (INFO)
    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        # Don't set LOG_LEVEL - should default to INFO (3)
        logger info Info message 2>&1
        logger debug Debug message 2>&1
    " 2>&1)

    assert_contains "INFO" "$output" "Should show INFO (default level)"
    assert_not_contains "DEBUG" "$output" "Should not show DEBUG (below default)"
end

function test_message_with_spaces
    echo ""
    echo "=== Test: Message with spaces ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 5
        logger info This is a message with many words 2>&1
    " 2>&1)

    assert_contains "This is a message with many words" "$output" "Should show full message"
end

function test_level_priority
    echo ""
    echo "=== Test: Level priority ==="

    # ERROR (1) < WARN (2) < INFO (3) < DEBUG (4) < TRACE (5)
    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        set -x LOG_LEVEL 3
        logger error Error 2>&1
        logger warn Warn 2>&1
        logger info Info 2>&1
        logger debug Debug 2>&1
        logger trace Trace 2>&1
    " 2>&1)

    assert_contains "ERROR" "$output" "ERROR should be shown (1 <= 3)"
    assert_contains "WARN" "$output" "WARN should be shown (2 <= 3)"
    assert_contains "INFO" "$output" "INFO should be shown (3 <= 3)"
    assert_not_contains "DEBUG" "$output" "DEBUG should not be shown (4 > 3)"
    assert_not_contains "TRACE" "$output" "TRACE should not be shown (5 > 3)"
end

# ---------------------------------------------------
#     Run all tests
# ---------------------------------------------------
function run_all_tests
    echo "=========================================="
    echo "Running logger tests"
    echo "=========================================="

    setup

    test_no_arguments
    test_error_level
    test_warn_level
    test_info_level
    test_debug_level
    test_trace_level
    test_error_shortcut
    test_warn_shortcut
    test_debug_shortcut
    test_log_level_filtering
    test_log_level_silent
    test_timestamp_flag
    test_color_flag
    test_style_flag
    test_help_flag
    test_stderr_for_errors
    test_exit_code
    test_default_log_level
    test_message_with_spaces
    test_level_priority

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
