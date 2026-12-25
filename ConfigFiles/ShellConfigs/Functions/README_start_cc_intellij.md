start_cc_intellij — Claude Code CLI Launcher for IntelliJ & LM Studio

A Fish shell function that performs environment pre-flight checks before launching Claude Code CLI attached to IntelliJ IDEA (/ide) and backed by a local LM Studio instance.

Overview

Before starting Claude Code, start_cc_intellij automatically verifies three prerequisites:
1. LM Studio Server Status: Confirms the local LM Studio server is active via lms server status.
2. Loaded Model Check: Verifies at least one model is loaded into memory via lms ps.
3. IntelliJ Built-in Server Check: Probes localhost:63342 using nc (netcat) to ensure IntelliJ's REST API is reachable for the /ide integration hook.
If all checks pass, it launches claude /ide. If any check fails, it logs an error and aborts with exit code 1.

Prerequisites

• Shell: Fish Shell
• CLI Tools:
	• claude (Claude Code CLI)
	• lms (LM Studio CLI)
	• jq (JSON processor)
	• nc (netcat, pre-installed on macOS)
	• logger (custom Fish logging function/utility supporting info and error levels)
• IntelliJ IDEA:
	• Open with your target project.
	• Built-in server enabled on port 63342 (Settings > Build, Execution, Deployment > Debugger > Built-in server).
• LM Studio:
	• Local server running with a model loaded in memory.

Installation

1. Save the function to your Fish functions directory for automatic loading:fish
~/.config/fish/functions/start_cc_intellij.fish
Use code with caution.
2. Reload your Fish configuration or open a new terminal session:fish
source ~/.config/fish/functions/start_cc_intellij.fish
Use code with caution.

Usage

Run the function directly inside IntelliJ's integrated terminal (or any terminal while IntelliJ is open):
fish
start_cc_intellij
Use code with caution.

Permission Modes (Optional Customization)

By default, the script launches Claude Code in standard protected mode:
fish
claude /ide
Use code with caution.
To run with unrestricted permissions (bypassing all confirmation prompts), comment out claude /ide and uncomment the bypass line in the script:
fish
claude --dangerously-skip-permissions /ide
Use code with caution.

Troubleshooting


Error Message	Cause	Fix
LM Studio service is NOT running.
	LM Studio local server is stopped.	Start the server with lms server start or open LM Studio and start the server.
LM Studio server is running on port ..., but NO models are loaded.
	Server is active, but memory is empty.	Load a model via lms load <model-key> (e.g., start_lmstudio qwen3.6-35b-a3b).
IntelliJ Built-in server NOT detected on port 63342.
	IntelliJ is closed or listening on a different port.	Open IntelliJ and verify Debugger > Built-in server port is set to 63342.

TroubleshootingExport to Sheets


Here is the complete guide in clean Markdown format ready to copy and paste into a .md file.
claude-code-permissions.md

Starting Claude Code CLI with Permission Options in IntelliJ Terminal

When launching Claude Code CLI inside the IntelliJ terminal, you can control its permission behavior at startup using the --permission-mode flag, granular tool flags (--allowedTools / --disallowedTools), or persistent rules in settings.json.

1. Startup Permission Modes (--permission-mode)

Pass --permission-mode <mode> when running claude in the IntelliJ terminal:

Command	Mode	File Edits	Shell / Bash Commands	Best For
claude --permission-mode default
	Manual	Asks	Asks	Unfamiliar codebases or strict review
claude --permission-mode acceptEdits
	Accept edits	Auto-approved	Asks	Daily feature work where you still review terminal commands
claude --permission-mode plan
	Plan	Blocked until plan is approved	Read-only / exploration	Architecture, refactoring plans, and code analysis
claude --permission-mode auto
	Auto	Classifier-approved	Classifier-approved (blocks risky calls)	Longer autonomous runs with safety guardrails
claude --permission-mode dontAsk
	Don't Ask	Denied unless allowlisted	Denied unless allowlisted	Locked-down runs restricted strictly to pre-approved tools
claude --dangerously-skip-permissions
	Bypass (bypassPermissions)	Auto-approved	Auto-approved (skips all prompts)	Isolated sandboxes or throwaway environments only

1. Startup Permission Modes (--permission-mode)Export to Sheets
Tip: Once inside a session, press Shift + Tab to cycle between modes on the fly. To include Bypass in that cycle without starting in it, add --allow-dangerously-skip-permissions.

2. Granular Tool & Command Flags

Combine a permission mode with --allowedTools or --disallowedTools to pre-approve or block specific actions for a single session:

Auto-approve safe test and git commands while asking for everything else

bash
claude --permission-mode acceptEdits \
  --allowedTools "Read" "Edit" "Bash(npm test *)" "Bash(mvn test *)" "Bash(./gradlew test *)" "Bash(git status *)" "Bash(git diff *)"
Use code with caution.

Block destructive commands even in permissive modes

bash
claude --permission-mode auto \
  --disallowedTools "Bash(rm -rf *)" "Bash(git push --force *)" "Bash(git reset --hard *)"
Use code with caution.

Lock down to strictly allowlisted operations (auto-denies anything else)

bash
claude --permission-mode dontAsk \
  --allowedTools "Read" "Grep" "Glob" "Bash(git log *)"
Use code with caution.

3. Persistent Defaults (settings.json) & Fish Shortcuts

Instead of typing long flags every time in IntelliJ's terminal, configure persistent defaults and shell abbreviations:

1. Set default rules in ~/.claude/settings.json (global) or .claude/settings.local.json (project-specific)

json
{
  "permissions": {
    "defaultMode": "acceptEdits",
    "allow": [
      "Read",
      "Glob",
      "Grep",
      "Bash(npm test *)",
      "Bash(mvn test *)",
      "Bash(git status *)",
      "Bash(git diff *)"
    ],
    "deny": [
      "Bash(rm -rf *)",
      "Bash(git push --force *)"
    ]
  }
}
Use code with caution.
Note: Terminal sessions ignore "auto" or "bypassPermissions" inside settings.json—those must be passed via CLI flags. You can also inspect or edit rules mid-session with /permissions.

2. Add Fish abbreviations in command_aliases.json

json
"_comment_claude": "Claude Code CLI permission profiles",
"cc": "claude --permission-mode acceptEdits",
"ccp": "claude --permission-mode plan",
"cca": "claude --permission-mode auto",
"ccy": "claude --dangerously-skip-permissions"
Use code with caution.
Would you like me to export this directly as a downloadable .md file or add a section covering environment variables for connecting Claude Code to LM Studio?
