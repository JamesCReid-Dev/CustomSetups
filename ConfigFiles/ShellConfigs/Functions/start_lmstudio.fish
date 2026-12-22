#!/usr/bin/env fish

function start_lmstudio

    logger -t info "Initializing LM Studio for qwen3.6-35b-a3b..."   

    # verify argument for model to load
    if not set -q argv[1]
        logger error "model not passed as argument, please specify model to load..."
        return 1
    else
        set -l modelName $argv[1] 
        set -l portNumber "1234"
        set -l studioHost "http://127.0.0.1:"
    end
    
    # Configure Local Anthropic Proxy Redirects
    set -gx ANTHROPIC_BASE_URL="http://localhost:1234"
    set -gx ANTHROPIC_AUTH_TOKEN="lmstudio"
    
    # Explicit IDE Integration Flags for Claude Code
    set -gx CLAUDE_IDE_PORT=$ij_port
    set -gx CLAUDE_IDE_TYPE="intellij"
    
    # Optimize Context & Default Model Targets for MacBook Pro M5 64GB
    set -gx CLAUDE_CODE_MAX_CONTEXT_TOKENS=128000
    set -gx CLAUDE_MODEL="qwen3.6-35b-a3b"
    set -gx ANTHROPIC_DEFAULT_SONNET_MODEL="qwen3.6-35b-a3b"
    set -gx ANTHROPIC_DEFAULT_HAIKU_MODEL="qwen3.6-35b-a3b"
    
    logger info "Engine configured to max context tokens ($CLAUDE_CODE_MAX_CONTEXT_TOKENS) for model: $CLAUDE_MODEL"
    
    logger debug "lms load $CLAUDE_MODEL --gpu=max --context-length=$CLAUDE_CODE_MAX_CONTEXT_TOKENS"
   
    
    # start the LM Studio app with model and context settings
    lms daemon up
    lms load $CLAUDE_MODEL --gpu=max --context-length=$CLAUDE_CODE_MAX_CONTEXT_TOKENS
    
    logger info "LM Studio is starting..."
    
    lms server start --port $portNumber
    
    while not curl -s -f "http://127.0.0.1:$portNumber/v1/models" >/dev/null
        sleep 1
    end
    
    logger -t info "LM Studio is ready!"
    
    logger info "monitoring logs..."
    lms log stream --source server
    
end    
