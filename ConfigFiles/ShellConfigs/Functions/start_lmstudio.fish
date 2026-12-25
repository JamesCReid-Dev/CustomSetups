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
   
    
    # start the LM Studio app with model and context settings
    lms daemon up
    lms load $modelName --gpu=max --context-length=$CLAUDE_CODE_MAX_CONTEXT_TOKENS
    
    logger info "LM Studio is starting..."
    
    lms server start --port $portNumber
    
    echo (lms ps --json 2>/dev/null) | jq -e --arg model $modelName 'any(.[]; .identifier == $model or .modeKey == $model or .path == $model)' >/dev/null
    if test $status -ne 0
        logger -t error "LM Studio did not start with loaded model ($modelName)!"
        return 1
    else
        logger -t info "LM Studio is ready!"
    end
    
end    
