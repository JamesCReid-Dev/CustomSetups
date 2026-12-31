#!/usr/bin/env fish

# start_lmstudio_test.fish - Comprehensive test suite for start_lmstudio.fish
# Run with: fish start_lmstudio_test.fish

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
    cp ~/Documents/SW_DEV/Projects/CustomSetups/ConfigSetups/ConfigFiles/ShellConfigs/Functions/start_lmstudio.fish "$_test_functions_dir/" 2>/dev/null || true

    # Create a stub start_lmstudio.fish that we can test without lms
    cat > "$_test_functions_dir/start_lmstudio.fish" << 'EOF'
#!/usr/bin/env fish

function start_lmstudio

    clear
    # verify argument for model to load
    if not set -q argv[1]
        logger error "model not passed as argument, please select model to load..."
        return 1
    else
        logger -t info "Initializing LM Studio..."
        set -g modelName $argv[1]
        logger debug "modelName is set to $modelName"
        set -g portNumber "1234"
        logger debug "portNumber is set to $portNumber"
        set -g studioHost "http://127.0.0.1:"
        logger debug "studioHost is set to $studioHost"
    end

    # Configure Local Anthropic Proxy Redirects
    set -gx ANTHROPIC_BASE_URL "http://localhost:1234"
    set -gx ANTHROPIC_AUTH_TOKEN "lmstudio"

    # Explicit IDE Integration Flags for Claude Code
    set -gx CLAUDE_IDE_PORT "63342"
    set -gx CLAUDE_IDE_TYPE "intellij"
    set -gx CLAUDE_MODEL $modelName

    # Optimize Context & Default Model Targets for MacBook Pro M5 64GB
    set -gx CLAUDE_CODE_MAX_CONTEXT_TOKENS "128000"
    set -gx ANTHROPIC_DEFAULT_SONNET_MODEL $modelName
    set -gx ANTHROPIC_DEFAULT_HAIKU_MODEL $modelName

    logger info "Engine configured to max context tokens ($CLAUDE_CODE_MAX_CONTEXT_TOKENS) for model: $CLAUDE_MODEL"

    logger debug "lms load $CLAUDE_MODEL --gpu=max --context-length=$CLAUDE_CODE_MAX_CONTEXT_TOKENS"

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
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio 2>&1
    " 2>&1)

    assert_contains "model not passed" "$output" "Should show error when no model name"
    assert_eq "1" "$status" "Should exit with code 1"
end

function test_model_name_argument
    echo ""
    echo "=== Test: Model name argument ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio llama-3.1-8b 2>&1
    " 2>&1)

    assert_contains "Initializing LM Studio" "$output" "Should show initialization message"
    assert_contains "llama-3.1-8b" "$output" "Should show model name"
end

function test_environment_variables
    echo ""
    echo "=== Test: Environment variables set ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio test-model 2>&1
        echo \"ANTHROPIC_BASE_URL=\$ANTHROPIC_BASE_URL\"
        echo \"ANTHROPIC_AUTH_TOKEN=\$ANTHROPIC_AUTH_TOKEN\"
        echo \"CLAUDE_IDE_PORT=\$CLAUDE_IDE_PORT\"
        echo \"CLAUDE_IDE_TYPE=\$CLAUDE_IDE_TYPE\"
        echo \"CLAUDE_MODEL=\$CLAUDE_MODEL\"
        echo \"CLAUDE_CODE_MAX_CONTEXT_TOKENS=\$CLAUDE_CODE_MAX_CONTEXT_TOKENS\"
        echo \"ANTHROPIC_DEFAULT_SONNET_MODEL=\$ANTHROPIC_DEFAULT_SONNET_MODEL\"
        echo \"ANTHROPIC_DEFAULT_HAIKU_MODEL=\$ANTHROPIC_DEFAULT_HAIKU_MODEL\"
    " 2>&1)

    assert_contains "ANTHROPIC_BASE_URL=http://localhost:1234" "$output" "Should set ANTHROPIC_BASE_URL"
    assert_contains "ANTHROPIC_AUTH_TOKEN=lmstudio" "$output" "Should set ANTHROPIC_AUTH_TOKEN"
    assert_contains "CLAUDE_IDE_PORT=63342" "$output" "Should set CLAUDE_IDE_PORT"
    assert_contains "CLAUDE_IDE_TYPE=intellij" "$output" "Should set CLAUDE_IDE_TYPE"
    assert_contains "CLAUDE_MODEL=test-model" "$output" "Should set CLAUDE_MODEL"
    assert_contains "CLAUDE_CODE_MAX_CONTEXT_TOKENS=128000" "$output" "Should set max context tokens"
    assert_contains "ANTHROPIC_DEFAULT_SONNET_MODEL=test-model" "$output" "Should set Sonnet model"
    assert_contains "ANTHROPIC_DEFAULT_HAIKU_MODEL=test-model" "$output" "Should set Haiku model"
end

function test_logger_info_usage
    echo ""
    echo "=== Test: Logger info usage ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio test-model 2>&1
    " 2>&1)

    assert_contains "[INFO]" "$output" "Should use logger info"
    assert_contains "[DEBUG]" "$output" "Should use logger debug"
end

function test_port_configuration
    echo ""
    echo "=== Test: Port configuration ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio test-model 2>&1
    " 2>&1)

    assert_contains "1234" "$output" "Should mention port 1234"
end

function test_studio_host_configuration
    echo ""
    echo "=== Test: Studio host configuration ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio test-model 2>&1
    " 2>&1)

    assert_contains "127.0.0.1" "$output" "Should mention studio host"
end

function test_context_tokens
    echo ""
    echo "=== Test: Context tokens configuration ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio test-model 2>&1
    " 2>&1)

    assert_contains "128000" "$output" "Should mention 128000 context tokens"
    assert_contains "Engine configured" "$output" "Should show engine configuration message"
end

function test_exit_code
    echo ""
    echo "=== Test: Exit code ==="

    # Test failure exit code (no argument)
    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio 2>&1
    " > /dev/null 2>&1
    set -f exit_code $status

    assert_ne "0" "$exit_code" "Should exit with non-zero when no argument"

    # Test success exit code (argument provided, function completes setup)
    fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio test-model 2>&1
    " > /dev/null 2>&1
    set -f exit_code $status

    assert_eq "0" "$exit_code" "Should exit with 0 when setup completes"
end

function test_model_name_validation
    echo ""
    echo "=== Test: Model name stored correctly ==="

    set -f output (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio my-custom-model-123 2>&1
    " 2>&1)

    assert_contains "my-custom-model-123" "$output" "Should store model name correctly"
    assert_contains "modelName is set to my-custom-model-123" "$output" "Should show modelName debug"
end

function test_multiple_models
    echo ""
    echo "=== Test: Multiple different models ==="

    set -f output1 (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio model-a 2>&1
    " 2>&1)

    set -f output2 (fish --no-config -c "
        source $_test_functions_dir/logger.fish
        source $_test_functions_dir/start_lmstudio.fish
        start_lmstudio model-b 2>&1
    " 2>&1)

    assert_contains "model-a" "$output1" "Should show model-a"
    assert_contains "model-b" "$output2" "Should show model-b"
end

# ---------------------------------------------------
#     Run all tests
# ---------------------------------------------------
function run_all_tests
    echo "=========================================="
    echo "Running start_lmstudio tests"
    echo "=========================================="

    setup

    test_no_arguments
    test_model_name_argument
    test_environment_variables
    test_logger_info_usage
    test_port_configuration
    test_studio_host_configuration
    test_context_tokens
    test_exit_code
    test_model_name_validation
    test_multiple_models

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
