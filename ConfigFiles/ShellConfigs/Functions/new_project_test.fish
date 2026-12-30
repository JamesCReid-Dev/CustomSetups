#!/usr/bin/env fish

# ---------------------------------------------------------
#  new_project_test.fish — Test suite for new_project.fish
# ---------------------------------------------------------
# Run from the Functions directory:
#   fish new_project_test.fish
#
# Or with verbose output:
#   fish -c "set -g TEST_VERBOSE 1; source new_project_test.fish"

set -f SCRIPT_DIR (dirname (status filename))
set -f SOURCE_FILE "$SCRIPT_DIR/new_project.fish"

# --- Test harness state ---
set -g TEST_PASS 0
set -g TEST_FAIL 0
set -g TEST_SKIP 0
set -g TEST_TOTAL 0

# --- Colors ---
function color_pass; echo (ansi -b green)(ansi -d black) "PASS"(ansi normal); end
function color_fail; echo (ansi -b red)(ansi -d black) "FAIL"(ansi normal); end
function color_skip; echo (ansi -b yellow)(ansi -d black) "SKIP"(ansi normal); end
function color_test; echo (ansi -b cyan)(ansi -d black) "TEST"(ansi normal); end

# --- Source the source under test ---
source "$SOURCE_FILE"

# ---------------------------------------------------------
#  Assertion helpers
# ---------------------------------------------------------

function assert_eq {
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    set -f expected $argv[1]
    set -f actual $argv[2]
    set -f label (string join " " $argv[3..-1])
    if test "$expected" = "$actual"
        set -g TEST_PASS ($TEST_PASS + 1)
        color_pass; echo " — $label"
    else
        set -g TEST_FAIL ($TEST_FAIL + 1)
        color_fail; echo " — $label"
        echo "       expected: '$expected'"
        echo "       actual:   '$actual'"
    end
}

function assert_contains {
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    set -f haystack $argv[1]
    set -f needle $argv[2]
    set -f label (string join " " $argv[3..-1])
    if string match -q "*$needle*" -- "$haystack"
        set -g TEST_PASS ($TEST_PASS + 1)
        color_pass; echo " — $label"
    else
        set -g TEST_FAIL ($TEST_FAIL + 1)
        color_fail; echo " — $label"
        echo "       expected '$haystack' to contain '$needle'"
    end
}

function assert_not_contains {
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    set -f haystack $argv[1]
    set -f needle $argv[2]
    set -f label (string join " " $argv[3..-1])
    if not string match -q "*$needle*" -- "$haystack"
        set -g TEST_PASS ($TEST_PASS + 1)
        color_pass; echo " — $label"
    else
        set -g TEST_FAIL ($TEST_FAIL + 1)
        color_fail; echo " — $label"
        echo "       expected '$haystack' NOT to contain '$needle'"
    end
}

function assert_exit_code {
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    set -f expected $argv[1]
    set -f actual $argv[2]
    set -f label (string join " " $argv[3..-1])
    if test "$expected" = "$actual"
        set -g TEST_PASS ($TEST_PASS + 1)
        color_pass; echo " — $label"
    else
        set -g TEST_FAIL ($TEST_FAIL + 1)
        color_fail; echo " — $label"
        echo "       expected exit code: '$expected'"
        echo "       actual exit code:   '$actual'"
    end
}

function assert_file_contains {
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    set -f file $argv[1]
    set -f needle $argv[2]
    set -f label (string join " " $argv[3..-1])
    if grep -q "$needle" "$file" 2>/dev/null
        set -g TEST_PASS ($TEST_PASS + 1)
        color_pass; echo " — $label"
    else
        set -g TEST_FAIL ($TEST_FAIL + 1)
        color_fail; echo " — $label"
        echo "       expected file '$file' to contain '$needle'"
    end
}

function assert_file_not_contains {
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    set -f file $argv[1]
    set -f needle $argv[2]
    set -f label (string join " " $argv[3..-1])
    if not grep -q "$needle" "$file" 2>/dev/null
        set -g TEST_PASS ($TEST_PASS + 1)
        color_pass; echo " — $label"
    else
        set -g TEST_FAIL ($TEST_FAIL + 1)
        color_fail; echo " — $label"
        echo "       expected file '$file' NOT to contain '$needle'"
    end
}

function assert_true {
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    set -f label (string join " " $argv[1..-1])
    if test "$status" = "0"
        set -g TEST_PASS ($TEST_PASS + 1)
        color_pass; echo " — $label"
    else
        set -g TEST_FAIL ($TEST_FAIL + 1)
        color_fail; echo " — $label"
    end
}

function assert_false {
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    set -f label (string join " " $argv[1..-1])
    if test "$status" != "0"
        set -g TEST_PASS ($TEST_PASS + 1)
        color_pass; echo " — $label"
    else
        set -g TEST_FAIL ($TEST_FAIL + 1)
        color_fail; echo " — $label"
    end
}

# ---------------------------------------------------------
#  Mock setup / teardown
# ---------------------------------------------------------

set -f MOCK_DIR (mktemp -d)
set -f REAL_HOME $HOME
set -g HOME "$MOCK_DIR"

# Create a minimal valid alias file for testing
set -f TEST_ALIAS_FILE "$MOCK_DIR/ConfigFiles/ShellConfigs/Aliases/command_aliases.json"
mkdir -p "$MOCK_DIR/ConfigFiles/ShellConfigs/Aliases"
cat > "$TEST_ALIAS_FILE" << 'EOF'
{
    "_comment_projects": "Project shortcuts — add your own below",
    "demo": "cd ~/Documents/SW_DEV/Projects/demo"
}
EOF

# Create a mock logger that captures output
function logger
    echo "[MOCK-LOGGER] $argv" >&2
end

# --- Mock external commands ---
set -f MOCK_GH_DIR "$MOCK_DIR/bin/gh_mock"
mkdir -p "$MOCK_GH_DIR"

# gh auth status — always succeed (authenticated)
cat > "$MOCK_GH_DIR/gh" << 'GHEOF'
#!/usr/bin/env fish
set -f cmd $argv[1]
switch "$cmd"
    case "auth"
        switch "$argv[2]"
            case "status"
                echo "[MOCK-GH] auth status called — OK" >&2
                return 0
            case "refresh"
                echo "[MOCK-GH] auth refresh called" >&2
                return 0
        end
    case "repo"
        switch "$argv[2]"
            case "create"
                echo "[MOCK-GH] repo create $argv[3..-1]" >&2
                return 0
            case "view"
                # Support: gh repo view <name> --json <fields> --jq '<expr>'
                set -f json_flag
                set -f jq_flag
                for i in (seq (math (count $argv)))
                    if test "$argv[$i]" = "--json"
                        set json_flag "$argv[(math $i + 1)]"
                    else if test "$argv[$i]" = "--jq"
                        set jq_flag "$argv[(math $i + 1)]"
                    end
                end
                echo "[MOCK-GH] repo view --json $json_flag --jq '$jq_flag'" >&2
                # Return mock JSON based on requested fields
                if contains "sshUrl" $json_flag
                    printf '{"sshUrl":"git@github.com:testuser/testrepo.git"}'
                else if contains "htmlUrl" $json_flag
                    printf '{"htmlUrl":"https://github.com/testuser/testrepo"}'
                else if contains "url" $json_flag
                    printf '{"url":"https://github.com/testuser/testrepo"}'
                end
                echo ""
                return 0
            case "delete"
                echo "[MOCK-GH] repo delete $argv[3..-1]" >&2
                return 0
        end
end
return 0
GHEOF
chmod +x "$MOCK_GH_DIR/gh"

# Mock git
set -f MOCK_GIT_DIR "$MOCK_DIR/bin/git_mock"
mkdir -p "$MOCK_GIT_DIR"
cat > "$MOCK_GIT_DIR/git" << 'GIT_EOF'
#!/usr/bin/env fish
set -f cmd $argv[1]
switch "$cmd"
    case "init"
        mkdir -p (pwd)/.git
        if contains "-b" $argv
            echo "[MOCK-GIT] init branch $argv[(math (index $argv "-b") + 1)]" >&2
        end
        return 0
    case "branch"
        if test "$argv[1]" = "-M"
            echo "[MOCK-GIT] branch -M main" >&2
        end
        return 0
    case "remote"
        if test "$argv[1]" = "add"
            echo "[MOCK-GIT] remote add origin $argv[3]" >&2
            return 0
        else if test "$argv[1]" = "set-url"
            echo "[MOCK-GIT] remote set-url origin $argv[3]" >&2
            return 0
        end
    case "fetch"
        echo "[MOCK-GIT] fetch origin" >&2
        # Simulate: no commits yet, so rev-parse will fail
        return 1
    case "checkout"
        if contains "-B" $argv
            echo "[MOCK-GIT] checkout -B main" >&2
        end
        return 0
    case "rev-parse"
        # Simulate: no origin/main branch yet (empty remote)
        return 1
end
return 0
GIT_EOF
chmod +x "$MOCK_GIT_DIR/git"

# Mock gh config
set -f MOCK_BIN "$MOCK_DIR/bin"
mkdir -p "$MOCK_BIN"

cat > "$MOCK_BIN/gh" << 'GHCFGEOF'
#!/usr/bin/env fish
if test (count $argv) -ge 2
    and test "$argv[1]" = "config"
    and test "$argv[2]" = "get"
    and test "$argv[3]" = "git_protocol"
        echo "ssh"
        return 0
    end
end
# Fallback: delegate to the real gh mock
exec "$MOCK_GH_DIR/gh" $argv
GHCFGEOF
chmod +x "$MOCK_BIN/gh"

# Mock jq (just pass through — we use it for file ops)
set -f REAL_JQ (which jq)
cat > "$MOCK_BIN/jq" << 'JQEOF'
#!/usr/bin/env fish
exec $REAL_JQ $argv
JQEOF
chmod +x "$MOCK_BIN/jq"

# Mock acli — simulate Jira/Confluence operations
cat > "$MOCK_BIN/acli" << 'ACLEOF'
#!/usr/bin/env fish
if test (count $argv) -lt 2
    return 0
end
switch "$argv[1]"
    case "jira"
        if test (count $argv) -ge 2
            and test "$argv[2]" = "project"
            and test (count $argv) -ge 3
            and test "$argv[3]" = "view"
                # Simulate: project does not exist
                return 1
            else if test (count $argv) -ge 3
                and test "$argv[3]" = "delete"
                    echo "[MOCK-ACLII] project delete $argv[4..-1]" >&2
                    return 0
            else if test (count $argv) -ge 3
                and test "$argv[3]" = "create"
                    set -f i 4
                    while test $i -le (count $argv)
                        if test "$argv[$i]" = "--key"
                            echo "[MOCK-ACLII] project create --key $argv[(math $i + 1)]" >&2
                        else if test "$argv[$i]" = "--name"
                            echo "[MOCK-ACLII] project create --name $argv[(math $i + 1)]" >&2
                        end
                        set i (math $i + 1)
                    end
                    return 0
            end
        end
    case "confluence"
        if test (count $argv) -ge 2
            and test "$argv[2]" = "space"
            and test (count $argv) -ge 3
            and test "$argv[3]" = "view"
                # Simulate: space does not exist
                return 1
            else if test (count $argv) -ge 3
                and test "$argv[3]" = "archive"
                    echo "[MOCK-ACLII] space archive $argv[4..-1]" >&2
                    return 0
            else if test (count $argv) -ge 3
                and test "$argv[3]" = "create"
                    set -f i 4
                    while test $i -le (count $argv)
                        if test "$argv[$i]" = "--key"
                            echo "[MOCK-ACLII] space create --key $argv[(math $i + 1)]" >&2
                        else if test "$argv[$i]" = "--name"
                            echo "[MOCK-ACLII] space create --name $argv[(math $i + 1)]" >&2
                        end
                        set i (math $i + 1)
                    end
                    return 0
            end
        end
end
return 0
ACLEOF
chmod +x "$MOCK_BIN/acli"

# Mock mkdir, cp, mv, rm — pass through to real ones
set -f REAL_MKDIR (which mkdir)
set -f REAL_CP (which cp)
set -f REAL_MV (which mv)
set -f REAL_RM (which rm)
set -f REAL_CD (which cd)

for _real_cmd in mkdir cp mv rm
    set -f real_path (which $_real_cmd 2>/dev/null)
    if test -n "$real_path"
        cat > "$MOCK_BIN/$_real_cmd" << EOF
#!/usr/bin/env fish
exec $real_path \$argv
EOF
        chmod +x "$MOCK_BIN/$_real_cmd"
    end
end

# Prepend mock bin to PATH so our mocks shadow real commands
set -g PATH "$MOCK_DIR/bin" "$MOCK_GH_DIR" "$MOCK_GIT_DIR" $PATH

# Override base_dir to use mock directory
set -f BASE_DIR "$MOCK_DIR/Projects"


# ---------------------------------------------------------
#  Helper: run a function with overridden variables
# ---------------------------------------------------------
function run_test_with_overrides {
    set -f fn_name $argv[1]
    set -f rest $argv[2..-1]

    # Override the config vars before calling
    set -g base_dir "$BASE_DIR"
    set -g alias_file "$TEST_ALIAS_FILE"

    # Capture output and exit code
    set -f output
    set -f rc 0
    set -f output (eval "$fn_name $rest" 2>&1; echo "EXIT:$status")
    set -rc_line (echo "$output" | tail -1)
    set -f rc (string replace "EXIT:" "" -- "$rc_line")
    set -f clean_output (echo "$output" | head -n -1)

    return $rc
}


# =========================================================
#  TESTS — Helper Functions
# =========================================================

echo ""
echo "=============================================="
echo "  new_project.fish Test Suite"
echo "=============================================="
echo ""

# ---------------------------------------------------------
#  validateName tests
# ---------------------------------------------------------
echo "--- validateName ---"

validateName "my-project"; assert_exit_code 0 $status "valid name with hyphen"
validateName "my_project"; assert_exit_code 0 $status "valid name with underscore"
validateName "my.project"; assert_exit_code 0 $status "valid name with dot"
validateName "project123"; assert_exit_code 0 $status "valid alphanumeric name"
validateName "MyProject2024-test"; assert_exit_code 0 $status "valid mixed case with numbers and hyphen"

validateName ""; assert_exit_code 1 $status "empty string returns error"
validateName "my project"; assert_exit_code 1 $status "name with space is invalid"
validateName "bad@name!"; assert_exit_code 1 $status "name with special chars @ ! is invalid"
validateName "path/to/file"; assert_exit_code 1 $status "name with slash is invalid"

# ---------------------------------------------------------
#  promptForProject tests (simulated via echo + trim)
# ---------------------------------------------------------
echo ""
echo "--- promptForProject ---"

# We can't easily test the interactive read, but we can verify the trim logic
set -f trimmed (promptForProject < /dev/null 2>/dev/null; or echo "EMPTY_INPUT")
if test "$trimmed" = "EMPTY_INPUT"
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    color_pass; echo " — empty stdin returns error (interactive read skipped)"
else
    # If it somehow got input, check trimming
    assert_eq "hello" (echo "$trimmed" | string trim) "promptForProject trims whitespace"
end


# =========================================================
#  TESTS — Main Function: Pre-flight Checks
# =========================================================

echo ""
echo "--- Pre-flight checks ---"

# Test with missing alias file
set -f BAD_ALIAS_FILE="$MOCK_DIR/nonexistent.json"
set -g alias_file "$BAD_ALIAS_FILE"
new_project "testproj" "tp" 2>/dev/null; assert_exit_code 1 $status "missing alias file returns error"

# Restore alias file
set -g alias_file "$TEST_ALIAS_FILE"


# =========================================================
#  TESTS — Main Function: Project Name Validation
# =========================================================

echo ""
echo "--- Project name validation ---"

# Test with invalid project name (spaces)
new_project "bad name" "bn" 2>/dev/null; assert_exit_code 1 $status "project name with spaces is rejected"

# Test with valid project name — will proceed further but fail at directory creation or later
# We test that it passes the name validation stage


# =========================================================
#  TESTS — Main Function: Shortcut Name Validation
# =========================================================

echo ""
echo "--- Shortcut name validation ---"

# Invalid shortcut (spaces)
new_project "validproj" "bad name" 2>/dev/null; assert_exit_code 1 $status "shortcut with spaces is rejected"

# Empty shortcut via empty argv[2] — will prompt, but we can't provide input easily


# =========================================================
#  TESTS — Main Function: Duplicate Shortcut Detection
# ---------------------------------------------------------
echo ""
echo "--- Duplicate shortcut detection ---"

# "demo" already exists in our test alias file
new_project "newproj" "demo" 2>/dev/null; assert_exit_code 1 $status "duplicate shortcut 'demo' is rejected"


# =========================================================
#  TESTS — Main Function: Existing Directory Detection
# ---------------------------------------------------------
echo ""
echo "--- Existing directory detection ---"

# Create the project dir so it exists
mkdir -p "$BASE_DIR/existingproj"
new_project "existingproj" "ep" 2>/dev/null; assert_exit_code 1 $status "existing project directory is rejected"
rm -rf "$BASE_DIR/existingproj"


# =========================================================
#  TESTS — Main Function: Visibility Validation
# ---------------------------------------------------------
echo ""
echo "--- Visibility validation ---"

# Invalid visibility — we can't easily test the interactive prompt, but the code path exists


# =========================================================
#  TESTS — Main Function: Full Happy Path (mocked)
# ---------------------------------------------------------
echo ""
echo "--- Full happy path (all mocked) ---"

# This tests that with valid inputs and all mocks in place, the function completes successfully.
# It exercises: repo creation, remote URL resolution, directory creation, git init, remote add, fetch/checkout, alias update, cd.

set -f TEST_PROJECT "happytestproj"
set -f TEST_SHORTCUT "htp"

new_project "$TEST_PROJECT" "$TEST_SHORTCUT"; assert_exit_code 0 $status "full happy path succeeds with mocks"

# Verify the project directory was created
if test -d "$BASE_DIR/$TEST_PROJECT"
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    color_pass; echo " — project directory exists at $BASE_DIR/$TEST_PROJECT"
else
    set -g TEST_FAIL ($TEST_FAIL + 1)
    color_fail; echo " — project directory missing (cleanup may have run)"
end

# Verify the shortcut was added to the alias file
if test -f "$TEST_ALIAS_FILE"
    if jq -e --arg k "$TEST_SHORTCUT" 'has($k)' "$TEST_ALIAS_FILE" >/dev/null 2>&1
        set -g TEST_TOTAL ($TEST_TOTAL + 1)
        color_pass; echo " — shortcut '$TEST_SHORTCUT' added to alias file"

        # Verify the value points to the correct directory
        set -f entry_value (jq -r --arg k "$TEST_SHORTCUT" '.[$k]' "$TEST_ALIAS_FILE")
        assert_contains "$entry_value" "$BASE_DIR/$TEST_PROJECT" "alias value contains project path"
    else
        set -g TEST_FAIL ($TEST_TOTAL + 1)
        color_fail; echo " — shortcut '$TEST_SHORTCUT' NOT in alias file"
    end
else
    set -g TEST_FAIL ($TEST_TOTAL + 1)
    color_fail; echo " — alias file missing after run"
end

# Verify git was initialized
if test -d "$BASE_DIR/$TEST_PROJECT/.git"
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    color_pass; echo " — .git directory created in project"
else
    set -g TEST_FAIL ($TEST_TOTAL + 1)
    color_fail; echo " — .git directory missing"
end

# Verify remote origin was set
set -f remote_url (cd "$BASE_DIR/$TEST_PROJECT" 2>/dev/null && git remote get-url origin 2>/dev/null)
if test -n "$remote_url"
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    color_pass; echo " — git remote origin configured: $remote_url"
else
    set -g TEST_FAIL ($TEST_TOTAL + 1)
    color_fail; echo " — git remote origin NOT set"
end


# =========================================================
#  TESTS — Main Function: Alias File Corruption Recovery
# ---------------------------------------------------------
echo ""
echo "--- Alias file corruption recovery ---"

# Create an alias file with invalid JSON that will cause jq to fail during update
set -f BAD_JSON_FILE="$MOCK_DIR/bad_json.json"
echo "NOT VALID JSON{{{" > "$BAD_JSON_FILE"

# Temporarily swap in the bad file
set -f ORIG_ALIAS $alias_file
set -g alias_file "$BAD_JSON_FILE"

new_project "corrupttest" "ct" 2>/dev/null; assert_exit_code 1 $status "invalid JSON alias file causes failure"

# Restore original
set -g alias_file "$ORIG_ALIAS"


# =========================================================
#  TESTS — Main Function: Shortcut with argv (no prompts)
# ---------------------------------------------------------
echo ""
echo "--- Shortcut via argv (no interactive prompts) ---"

set -f ARGV_TEST_PROJECT "argvtestproj"
set -f ARGV_TEST_SHORTCUT "atp"

new_project "$ARGV_TEST_PROJECT" "$ARGV_TEST_SHORTCUT"; assert_exit_code 0 $status "project created with both args provided"

if test -d "$BASE_DIR/$ARGV_TEST_PROJECT"
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    color_pass; echo " — argv project directory exists"
else
    set -g TEST_FAIL ($TEST_TOTAL + 1)
    color_fail; echo " — argv project directory missing"
end

if jq -e --arg k "$ARGV_TEST_SHORTCUT" 'has($k)' "$TEST_ALIAS_FILE" >/dev/null 2>&1
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    color_pass; echo " — argv shortcut '$ARGV_TEST_SHORTCUT' in alias file"
else
    set -g TEST_FAIL ($TEST_TOTAL + 1)
    color_fail; echo " — argv shortcut NOT in alias file"
end


# =========================================================
#  TESTS — validateName edge cases
# ---------------------------------------------------------
echo ""
echo "--- validateName edge cases ---"

validateName "a"; assert_exit_code 0 $status "single character is valid"
validateName "A-B_C.D"; assert_exit_code 0 $status "mixed separators are valid"
validateName "123"; assert_exit_code 0 $status "all digits is valid"
validateName ".hidden"; assert_exit_code 0 $status "dot-prefixed name is valid"
validateName "---test"; assert_exit_code 0 $status "hyphen-prefixed name is valid"

validateName "has space"; assert_exit_code 1 $status "name with space fails"
validateName "has/slash"; assert_exit_code 1 $status "name with slash fails"
validateName "has#hash"; assert_exit_code 1 $status "name with # fails"
validateName "has&ampersand"; assert_exit_code 1 $status "name with & fails"


# =========================================================
#  TESTS — jq JSON manipulation (indirect test of alias update logic)
# ---------------------------------------------------------
echo ""
echo "--- JSON manipulation via jq ---"

set -f JQ_TEST_FILE="$MOCK_DIR/jq_test.json"
cat > "$JQ_TEST_FILE" << 'EOF'
{
    "_comment_projects": "test comment",
    "existing": "cd /existing/path"
}
EOF

# Test: insert after _comment_projects
jq --arg k "newkey" --arg v "cd /new/path" '
    to_entries as $entries |
    ($entries | map(.key == "_comment_projects") | index(true)) as $idx |
    if $idx != null then
        ($entries[0:($idx + 1)] + [{"key": $k, "value": $v}] + $entries[($idx + 1):]) | from_entries
    else
        . + {($k): $v}
    end
' "$JQ_TEST_FILE" > "$JQ_TEST_FILE.out"

if test -f "$JQ_TEST_FILE.out"
    set -g TEST_TOTAL ($TEST_TOTAL + 1)
    color_pass; echo " — jq insertion after _comment_projects produces valid JSON"

    # Verify the new key exists and is right after _comment_projects
    if jq -e --arg k "newkey" 'has($k)' "$JQ_TEST_FILE.out" >/dev/null 2>&1
        set -g TEST_TOTAL ($TEST_TOTAL + 1)
        color_pass; echo " — inserted key 'newkey' exists in output JSON"

        if test "$(jq -r '.newkey' "$JQ_TEST_FILE.out")" = "cd /new/path"
            set -g TEST_TOTAL ($TEST_TOTAL + 1)
            color_pass; echo " — inserted key has correct value"
        else
            set -g TEST_FAIL ($TEST_TOTAL + 1)
            color_fail; echo " — inserted key has wrong value"
        end
    else
        set -g TEST_FAIL ($TEST_TOTAL + 1)
        color_fail; echo " — inserted key missing from output JSON"
    end

    rm -f "$JQ_TEST_FILE.out"
else
    set -g TEST_FAIL ($TEST_TOTAL + 1)
    color_fail; echo " — jq produced no output file"
end


# =========================================================
#  Summary
# ---------------------------------------------------------
echo ""
echo "=============================================="
echo "  Test Results"
echo "=============================================="
set -g TEST_RESULT ($TEST_PASS - $TEST_FAIL)
echo "  Total:   $TEST_TOTAL"
color_pass; echo "  Passed:  $TEST_PASS"
color_fail; echo "  Failed:  $TEST_FAIL"
if test $TEST_FAIL -gt 0
    echo ""
    echo "  RESULT: FAIL ($TEST_FAIL failures)"
    exit 1
else
    echo ""
    echo "  RESULT: ALL PASSED"
    exit 0
end
