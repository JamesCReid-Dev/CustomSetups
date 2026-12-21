#!/usr/bin/env fish

function stop_lmstudio

echo "--> stopping LM Studio..."

    # Configure Local Anthropic Proxy Redirects
    unset ANTHROPIC_BASE_URL="http://localhost:1234"
    unset ANTHROPIC_AUTH_TOKEN="lmstudio"
    
    # Explicit IDE Integration Flags for Claude Code
    unset CLAUDE_IDE_PORT=$ij_port
    unset CLAUDE_IDE_TYPE="intellij"
    
    # 5. Optimize Context & Default Model Targets for your 64GB M5 Pro Mac
    unset CLAUDE_CODE_MAX_CONTEXT_TOKENS=128000
    unset CLAUDE_MODEL="qwen3.6-35b-a3b"
    unset ANTHROPIC_DEFAULT_SONNET_MODEL="qwen3.6-35b-a3b"
    unset ANTHROPIC_DEFAULT_HAIKU_MODEL="qwen3.6-35b-a3b"
    

    # graceful shutdown of LM Studio
    lms server stop
    lms unload --all
    pkill -f "LM Studio"
    lms daemon down
   
echo "---> LM Studio is terminated!"
    
end    
