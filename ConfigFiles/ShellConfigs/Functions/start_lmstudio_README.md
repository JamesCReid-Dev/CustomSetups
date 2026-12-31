# start_lmstudio

Start LM Studio, load a specified model, and configure the environment for local LLM development with Claude Code.

## Overview

`start_lmstudio` launches the LM Studio application, loads a specified model with GPU acceleration, starts the local server, and configures all necessary environment variables for Claude Code integration with IntelliJ.

## Usage

```fish
start_lmstudio <model_name>
```

## Arguments

| Argument | Description | Required |
|----------|-------------|----------|
| `<model_name>` | Name of the model to load (e.g., `llama-3.1-8b`) | Yes |

## Environment Variables Set

| Variable | Value | Purpose |
|----------|-------|---------|
| `ANTHROPIC_BASE_URL` | `http://localhost:1234` | Redirects Anthropic API calls to local LM Studio |
| `ANTHROPIC_AUTH_TOKEN` | `lmstudio` | Authentication token for local server |
| `CLAUDE_IDE_PORT` | `63342` | IntelliJ Built-in server port |
| `CLAUDE_IDE_TYPE` | `intellij` | IDE type for Claude Code |
| `CLAUDE_MODEL` | `<model_name>` | Default model for Claude Code |
| `CLAUDE_CODE_MAX_CONTEXT_TOKENS` | `128000` | Max context tokens (optimized for M5 64GB) |
| `ANTHROPIC_DEFAULT_SONNET_MODEL` | `<model_name>` | Default model for Sonnet API calls |
| `ANTHROPIC_DEFAULT_HAIKU_MODEL` | `<model_name>` | Default model for Haiku API calls |

## Behavior

1. **Validates** that a model name argument is provided
2. **Configures** environment variables for local Anthropic proxy
3. **Starts** the LM Studio daemon
4. **Loads** the specified model with GPU acceleration and context length settings
5. **Starts** the local server on port 1234
6. **Verifies** that the model is loaded successfully

## Output

```
[INFO] Initializing LM Studio...
[DEBUG] modelName is set to <model_name>
[DEBUG] portNumber is set to 1234
[INFO] Engine configured to max context tokens (128000) for model: <model_name>
[DEBUG] lms load <model_name> --gpu=max --context-length=128000
LM Studio is starting...
[INFO] LM Studio is ready!
```

## Requirements

- **LM Studio** (`lms` CLI) — installed and available in PATH
- **`jq`** — for verifying model load status
- **Fish shell** (tested on fish 3.x)
- **logger.fish** — in the same directory (automatically sourced)

## Model Verification

After starting, the function verifies the model loaded by checking:
```fish
lms ps --json | any(.[]; .identifier == $model or .modeKey == $model or .path == $model)
```

If verification fails, the function returns an error.

## Notes

- The function is designed for MacBook Pro M5 64GB configurations
- Model loading uses maximum GPU acceleration (`--gpu=max`)
- Context length is set to 128,000 tokens for optimal performance
- The environment variables persist for the current shell session
- Use `stop_lmstudio` to clean up the environment

## See Also

- `stop_lmstudio` — Stop LM Studio and clean up environment
- `start_cc_intellij` — Start Claude Code with local LM Studio bridge
- `check_log_level` — Check current logging configuration
