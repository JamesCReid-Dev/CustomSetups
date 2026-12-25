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
    lms unload --all
    
    # graceful shutdown of LM Studio
    lms server stop
    
    # shutdown any daemon services
    lms daemon down
    
    # terminate any processes running that were missed
    pkill -f "LM Studio"
   
logger -t info "LM Studio is terminated!"
    
end    
