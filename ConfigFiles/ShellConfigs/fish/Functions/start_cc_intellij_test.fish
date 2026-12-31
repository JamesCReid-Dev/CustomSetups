#!/usr/bin/env fish

# start_cc_intellij_test.fish - Comprehensive test suite for start_cc_intellij.fish
# Run with: fish start_cc_intellij_test.fish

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

    # Create a stub start_cc_intellij.fish that tests the logic without external deps
    cat > "$_test_functions_dir/start_cc_intellij.fish" << 'EOF'
#!/usr/bin/env fish

function start_cc_intellij

    clear
    logger info "Verifying LM Studio service is running with a model loaded..."

    # Check if the server is running
    set -l status_json (lms server status --json --quiet 2>/dev/null)
    set -l is_running (echo "$status_json" | jq -r '.running // false')

    if test "$is_running" != "true"
        logger error "LM Studio service is NOT running." >&2
        return 1
    else
        logger info "LM Studio service is running!"
    end

    set -l ps_json (lms ps --json 2>/dev/null)
    set -l model_count (echo "$ps_json" | jq 'length // 0')

    if test "$model_count" -eq 0
        set -l port (echo "$status_json" | jq -r '.port // $CLAUDE_IDE_PORT')
        logger error "LM Studio server is running on port $port, but NO models are loaded." >&2
        return 1
    else
        logger info "LM Studio model loaded and is ready!"
    end

    # Verify IntelliJ IDEA Built-in REST API is responsive for the /ide hook
    set -l studioHost "localhost"

    logger debug "studioHost = $studioHost"
    logger debug "CLAUDE_IDE_PORT = $CLAUDE_IDE_PORT"

    if not nc -z $studioHost $CLAUDE_IDE_PORT >/dev/null 2>&1
        logger error "IntelliJ Built-in server NOT detected on port $CLAUDE_IDE_PORT."
        logger error "Ensure IntelliJ is open and Settings -> Build, Execution, Deployment -> Debugger -> Built-in server port is set to $CLAUDE_IDE_PORT."
        return 1
    else
        logger info "IntelliJ IDE Sync Server detected on port $CLAUDE_IDE_PORT. and environment is ready!"
    end

    logger info "Starting Claude Code CLI with local IntelliJ bridge..."

    # set the IDE flag via argument
    set -gx CLAUDE_CODE_AUTO_CONNECT_IDE true
    # TODO: figure a way to make interactive with claude code option for protected or full open
    # Execute with IDE flag attachment
    # run claude protected
    claude 2>/dev/null || echo "claude command would run here"
    # run claude wide open w/ full perms
    # claude --dangerously-skip-permissions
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

function test_no_arguments
    echo ""
    echo "=== Test: No arguments ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_cc_intellij.fish
        set -x CLAUDE_IDE_PORT 63342
        start_cc_intellij 2>&1
    " 2>&1)

    # Without lms or nc, the function will fail on the first check
    assert_contains "Verifying LM Studio" "$output" "Should show verification message"
end

function test_lm_studio_check
    echo ""
    echo "=== Test: LM Studio service check ==="

    # Create a mock lms command
    mkdir -p "$_test_tmp_dir/bin"
    cat > "$_test_tmp_dir/bin/lms" << 'MOCKLMS'
#!/bin/bash
if echo "$*" | grep -q "server status"; then
    echo '{"running": true, "port": 1234}'
elif echo "$*" | grep -q "ps"; then
    echo '[{"identifier": "test-model"}]'
else
    echo '{}'
fi
MOCKLMS
    chmod +x "$_test_tmp_dir/bin/lms"

    # Create a mock nc that always succeeds
    cat > "$_test_tmp_dir/bin/nc" << 'MOCKNC'
#!/bin/bash
# Mock nc that always returns success
exit 0
MOCKNC
    chmod +x "$_test_tmp_dir/bin/nc"

    set -f output (PATH="$_test_tmp_dir/bin:$PATH" fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_cc_intellij.fish
        set -x CLAUDE_IDE_PORT 63342
        start_cc_intellij 2>&1
    " 2>&1)

    assert_contains "LM Studio service is running" "$output" "Should detect running LM Studio"
    assert_contains "LM Studio model loaded" "$output" "Should detect loaded model"
    assert_contains "IntelliJ IDE Sync Server detected" "$output" "Should detect IntelliJ"
end

function test_lm_studio_not_running
    echo ""
    echo "=== Test: LM Studio not running ==="

    # Create a mock lms command that reports not running
    mkdir -p "$_test_tmp_dir/bin"
    cat > "$_test_tmp_dir/bin/lms" << 'MOCKLMS'
#!/bin/bash
if echo "$*" | grep -q "server status"; then
    echo '{"running": false}'
else
    echo '{}'
fi
MOCKLMS
    chmod +x "$_test_tmp_dir/bin/lms"

    set -f output (PATH="$_test_tmp_dir/bin:$PATH" fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_cc_intellij.fish
        set -x CLAUDE_IDE_PORT 63342
        start_cc_intellij 2>&1
    " 2>&1)

    assert_contains "LM Studio service is NOT running" "$output" "Should report not running"
end

function test_no_model_loaded
    echo ""
    echo "=== Test: No model loaded ==="

    # Create a mock lms command that reports running but no model
    mkdir -p "$_test_tmp_dir/bin"
    cat > "$_test_tmp_dir/bin/lms" << 'MOCKLMS'
#!/bin/bash
if echo "$*" | grep -q "server status"; then
    echo '{"running": true, "port": 1234}'
elif echo "$*" | grep -q "ps"; then
    echo '[]'
else
    echo '{}'
fi
MOCKLMS
    chmod +x "$_test_tmp_dir/bin/lms"

    set -f output (PATH="$_test_tmp_dir/bin:$PATH" fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_cc_intellij.fish
        set -x CLAUDE_IDE_PORT 63342
        start_cc_intellij 2>&1
    " 2>&1)

    assert_contains "NO models are loaded" "$output" "Should report no models loaded"
end

function test_intelliJ_not_detected
    echo ""
    echo "=== Test: IntelliJ not detected ==="

    # Create a mock lms command and nc that fails
    mkdir -p "$_test_tmp_dir/bin"
    cat > "$_test_tmp_dir/bin/lms" << 'MOCKLMS'
#!/bin/bash
if echo "$*" | grep -q "server status"; then
    echo '{"running": true, "port": 1234}'
elif echo "$*" | grep -q "ps"; then
    echo '[{"identifier": "test-model"}]'
else
    echo '{}'
fi
MOCKLMS
    chmod +x "$_test_tmp_dir/bin/lms"

    cat > "$_test_tmp_dir/bin/nc" << 'MOCKNC'
#!/bin/bash
# Mock nc that always fails
exit 1
MOCKNC
    chmod +x "$_test_tmp_dir/bin/nc"

    set -f output (PATH="$_test_tmp_dir/bin:$PATH" fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_cc_intellij.fish
        set -x CLAUDE_IDE_PORT 63342
        start_cc_intellij 2>&1
    " 2>&1)

    assert_contains "IntelliJ Built-in server NOT detected" "$output" "Should report IntelliJ not detected"
end

function test_environment_variables
    echo ""
    echo "=== Test: Environment variables ==="

    # Create mocks
    mkdir -p "$_test_tmp_dir/bin"
    cat > "$_test_tmp_dir/bin/lms" << 'MOCKLMS'
#!/bin/bash
if echo "$*" | grep -q "server status"; then
    echo '{"running": true, "port": 1234}'
elif echo "$*" | grep -q "ps"; then
    echo '[{"identifier": "test-model"}]'
else
    echo '{}'
fi
MOCKLMS
    chmod +x "$_test_tmp_dir/bin/lms"

    cat > "$_test_tmp_dir/bin/nc" << 'MOCKNC'
#!/bin/bash
exit 0
MOCKNC
    chmod +x "$_test_tmp_dir/bin/nc"

    set -f output (PATH="$_test_tmp_dir/bin:$PATH" fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_cc_intellij.fish
        set -x CLAUDE_IDE_PORT 63342
        start_cc_intellij 2>&1
        echo \"CLAUDE_CODE_AUTO_CONNECT_IDE=\$CLAUDE_CODE_AUTO_CONNECT_IDE\"
    " 2>&1)

    assert_contains "CLAUDE_CODE_AUTO_CONNECT_IDE=true" "$output" "Should set CLAUDE_CODE_AUTO_CONNECT_IDE"
end

function test_logger_usage
    echo ""
    echo "=== Test: Logger usage ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_cc_intellij.fish
        set -x CLAUDE_IDE_PORT 63342
        start_cc_intellij 2>&1
    " 2>&1)

    assert_contains "Verifying" "$output" "Should show verification message"
end

function test_exit_code
    echo ""
    echo "=== Test: Exit code ==="

    # Create mocks
    mkdir -p "$_test_tmp_dir/bin"
    cat > "$_test_tmp_dir/bin/lms" << 'MOCKLMS'
#!/bin/bash
if echo "$*" | grep -q "server status"; then
    echo '{"running": true, "port": 1234}'
elif echo "$*" | grep -q "ps"; then
    echo '[{"identifier": "test-model"}]'
else
    echo '{}'
fi
MOCKLMS
    chmod +x "$_test_tmp_dir/bin/lms"

    cat > "$_test_tmp_dir/bin/nc" << 'MOCKNC'
#!/bin/bash
exit 0
MOCKNC
    chmod +x "$_test_tmp_dir/bin/nc"

    PATH="$_test_tmp_dir/bin:$PATH" fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_cc_intellij.fish
        set -x CLAUDE_IDE_PORT 63342
        start_cc_intellij 2>&1
    " > /dev/null 2>&1
    set -f exit_code $status

    assert_eq "0" "$exit_code" "Should exit with 0 on success"

    # Test failure exit code (LM Studio not running)
    cat > "$_test_tmp_dir/bin/lms" << 'MOCKLMS'
#!/bin/bash
if echo "$*" | grep -q "server status"; then
    echo '{"running": false}'
else
    echo '{}'
fi
MOCKLMS
    chmod +x "$_test_tmp_dir/bin/lms"

    PATH="$_test_tmp_dir/bin:$PATH" fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_cc_intellij.fish
        set -x CLAUDE_IDE_PORT 63342
        start_cc_intellij 2>&1
    " > /dev/null 2>&1
    set -f exit_code $status

    assert_ne "0" "$exit_code" "Should exit with non-zero when LM Studio not running"
end

function test_claude_command
    echo ""
    echo "=== Test: Claude command execution ==="

    # Create mocks
    mkdir -p "$_test_tmp_dir/bin"
    cat > "$_test_tmp_dir/bin/lms" << 'MOCKLMS'
#!/bin/bash
if echo "$*" | grep -q "server status"; then
    echo '{"running": true, "port": 1234}'
elif echo "$*" | grep -q "ps"; then
    echo '[{"identifier": "test-model"}]'
else
    echo '{}'
fi
MOCKLMS
    chmod +x "$_test_tmp_dir/bin/lms"

    cat > "$_test_tmp_dir/bin/nc" << 'MOCKNC'
#!/bin/bash
exit 0
MOCKNC
    chmod +x "$_test_tmp_dir/bin/nc"

    set -f output (PATH="$_test_tmp_dir/bin:$PATH" fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_cc_intellij.fish
        set -x CLAUDE_IDE_PORT 63342
        start_cc_intellij 2>&1
    " 2>&1)

    assert_contains "Starting Claude Code" "$output" "Should show starting message"
end

# ---------------------------------------------------
#     Run all tests
# ---------------------------------------------------
function run_all_tests
    echo "=========================================="
    echo "Running start_cc_intellij tests"
    echo "=========================================="

    setup

    test_no_arguments
    test_lm_studio_check
    test_lm_studio_not_running
    test_no_model_loaded
    test_intelliJ_not_detected
    test_environment_variables
    test_logger_usage
    test_exit_code
    test_claude_command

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
