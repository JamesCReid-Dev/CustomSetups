# stop_lmstudio

Stop LM Studio, unload all models, and clean up environment variables.

## Overview

`stop_lmstudio` performs a complete shutdown of LM Studio and cleans up all environment variables set by `start_lmstudio`. This ensures a clean environment when switching between local and remote LLM configurations.

## Usage

```fish
stop_lmstudio
```

No arguments or options — just run the function.

## Behavior

The function performs cleanup in this order:

1. **Unsets environment variables** — Removes all variables set by `start_lmstudio`
2. **Unloads models** — Unloads all loaded models from LM Studio
3. **Stops server** — Stops the local Anthropic proxy server
4. **Shuts down daemon** — Stops the LM Studio background daemon
5. **Kills remaining processes** — Ensures no LM Studio processes are left running

## Environment Variables Unset

| Variable | Purpose |
|----------|---------|
| `ANTHROPIC_BASE_URL` | Local Anthropic proxy URL |
| `ANTHROPIC_AUTH_TOKEN` | Local server auth token |
| `CLAUDE_IDE_PORT` | IntelliJ Built-in server port |
| `CLAUDE_IDE_TYPE` | IDE type for Claude Code |
| `CLAUDE_CODE_MAX_CONTEXT_TOKENS` | Max context tokens setting |
| `CLAUDE_MODEL` | Default model for Claude Code |
| `ANTHROPIC_DEFAULT_SONNET_MODEL` | Default model for Sonnet API calls |
| `ANTHROPIC_DEFAULT_HAIKU_MODEL` | Default model for Haiku API calls |

## Output

```
[INFO] stopping LM Studio...
[INFO] LM Studio is terminated!
```

## Requirements

- **LM Studio** (`lms` CLI) — installed and available in PATH
- **Fish shell** (tested on fish 3.x)
- **logger.fish** — in the same directory (automatically sourced)
- **`pkill`** — for terminating remaining processes

## Notes

- This function is the companion to `start_lmstudio` — it reverses all setup
- Environment variables are unset (not just modified) to restore previous values
- The function uses `pkill -f "LM Studio"` as a safety net for any remaining processes
- No confirmation is prompted — the shutdown is immediate

## See Also

- `start_lmstudio` — Start LM Studio and configure environment
- `start_cc_intellij` — Start Claude Code with local LM Studio bridge
- `check_log_level` — Check current logging configuration
