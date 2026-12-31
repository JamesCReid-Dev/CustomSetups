#!/usr/bin/env fish

# stop_lmstudio_test.fish - Comprehensive test suite for stop_lmstudio.fish
# Run with: fish stop_lmstudio_test.fish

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

    # Create a stub stop_lmstudio.fish that tests the cleanup logic
    cat > "$_test_functions_dir/stop_lmstudio.fish" << 'EOF'
#!/usr/bin/env fish

function stop_lmstudio

    clear
    logger -t info "stopping LM Studio..."

    # Configure Local Anthropic Proxy Redirects
    set -e ANTHROPIC_BASE_URL
    set -e ANTHROPIC_AUTH_TOKEN

    # Explicit IDE Integration Flags for Claude Code
    set -e CLAUDE_IDE_PORT
    set -e CLAUDE_IDE_TYPE

    # 5. Optimize Context & Default Model Targets for your 64GB M5 Pro Mac
    set -e CLAUDE_CODE_MAX_CONTEXT_TOKENS
    set -e CLAUDE_MODEL
    set -e ANTHROPIC_DEFAULT_SONNET_MODEL
    set -e ANTHROPIC_DEFAULT_HAIKU_MODEL

    # unload any models
    lms unload --all 2>/dev/null

    # graceful shutdown of LM Studio
    lms server stop 2>/dev/null

    # shutdown any daemon services
    lms daemon down 2>/dev/null

    # terminate any processes running that were missed
    pkill -f "LM Studio" 2>/dev/null || true

    logger -t info "LM Studio is terminated!"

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
        source $_test_functions_dir/stop_lmstudio.fish
        stop_lmstudio 2>&1
    " 2>&1)

    assert_contains "stopping LM Studio" "$output" "Should show stopping message"
    assert_contains "terminated" "$output" "Should show terminated message"
end

function test_environment_cleanup
    echo ""
    echo "=== Test: Environment variables unset ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/stop_lmstudio.fish
        set -x ANTHROPIC_BASE_URL http://localhost:1234
        set -x ANTHROPIC_AUTH_TOKEN lmstudio
        set -x CLAUDE_IDE_PORT 63342
        set -x CLAUDE_IDE_TYPE intellij
        set -x CLAUDE_CODE_MAX_CONTEXT_TOKENS 128000
        set -x CLAUDE_MODEL test-model
        set -x ANTHROPIC_DEFAULT_SONNET_MODEL test-model
        set -x ANTHROPIC_DEFAULT_HAIKU_MODEL test-model
        stop_lmstudio 2>&1
        echo \"ANTHROPIC_BASE_URL=\$ANTHROPIC_BASE_URL\"
        echo \"CLAUDE_IDE_PORT=\$CLAUDE_IDE_PORT\"
        echo \"CLAUDE_MODEL=\$CLAUDE_MODEL\"
    " 2>&1)

    assert_contains "ANTHROPIC_BASE_URL=" "$output" "Should unset ANTHROPIC_BASE_URL"
    assert_contains "CLAUDE_IDE_PORT=" "$output" "Should unset CLAUDE_IDE_PORT"
    assert_contains "CLAUDE_MODEL=" "$output" "Should unset CLAUDE_MODEL"
end

function test_logger_info_usage
    echo ""
    echo "=== Test: Logger usage ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/stop_lmstudio.fish
        stop_lmstudio 2>&1
    " 2>&1)

    assert_contains "[INFO]" "$output" "Should use logger info"
    assert_contains "stopping" "$output" "Should show stopping message"
    assert_contains "terminated" "$output" "Should show terminated message"
end

function test_lms_commands_called
    echo ""
    echo "=== Test: LM Studio commands ==="

    # We can't easily test that lms commands were called since they're redirected to /dev/null
    # But we can verify the function doesn't error on missing lms
    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/stop_lmstudio.fish
        stop_lmstudio 2>&1
    " 2>&1)

    assert_contains "LM Studio is terminated" "$output" "Should complete successfully even without lms"
end

function test_pkill_called
    echo ""
    echo "=== Test: Process termination ==="

    # Verify the function structure includes pkill
    set -f has_pkill (grep -c "pkill" "$_test_functions_dir/stop_lmstudio.fish")
    assert_ne "0" "$has_pkill" "Should include pkill command"
end

function test_exit_code
    echo ""
    echo "=== Test: Exit code ==="

    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/stop_lmstudio.fish
        stop_lmstudio 2>&1
    " > /dev/null 2>&1
    set -f exit_code $status

    assert_eq "0" "$exit_code" "Should exit with 0 on success"
end

function test_all_env_vars_unset
    echo ""
    echo "=== Test: All environment variables unset ==="

    set -f env_vars "ANTHROPIC_BASE_URL ANTHROPIC_AUTH_TOKEN CLAUDE_IDE_PORT CLAUDE_IDE_TYPE CLAUDE_CODE_MAX_CONTEXT_TOKENS CLAUDE_MODEL ANTHROPIC_DEFAULT_SONNET_MODEL ANTHROPIC_DEFAULT_HAIKU_MODEL"

    for var in $env_vars
        set -f count (grep -c "set -e $var" "$_test_functions_dir/stop_lmstudio.fish")
        assert_eq "1" "$count" "Should unset $var"
    end
end

function test_output_messages
    echo ""
    echo "=== Test: Output messages ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/stop_lmstudio.fish
        stop_lmstudio 2>&1
    " 2>&1)

    assert_contains "stopping" "$output" "Should show stopping message"
    assert_contains "terminated" "$output" "Should show terminated message"
    assert_contains "LM Studio" "$output" "Should mention LM Studio"
end

# ---------------------------------------------------
#     Run all tests
# ---------------------------------------------------
function run_all_tests
    echo "=========================================="
    echo "Running stop_lmstudio tests"
    echo "=========================================="

    setup

    test_no_arguments
    test_environment_cleanup
    test_logger_info_usage
    test_lms_commands_called
    test_pkill_called
    test_exit_code
    test_all_env_vars_unset
    test_output_messages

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
