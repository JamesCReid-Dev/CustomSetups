#!/usr/bin/env fish

function start_lmstudio_qwen4-35b-a3b

echo "--> initializing LM Studio for qwen4-35b-a3b..."

    # Configure Local Anthropic Proxy Redirects
    export ANTHROPIC_BASE_URL="http://localhost:1234"
    export ANTHROPIC_AUTH_TOKEN="lmstudio"
    #export ANTHROPIC_API_KEY="lmstudio" # Bypasses CLI validation loop
    
    # 4. Explicit IDE Integration Flags for Claude Code
    export CLAUDE_IDE_PORT=$ij_port
    export CLAUDE_IDE_TYPE="intellij"
    
    # 5. Optimize Context & Default Model Targets for your 64GB M5 Pro Mac
    export CLAUDE_CODE_MAX_CONTEXT_TOKENS=128000
    export CLAUDE_MODEL="qwen4-35b-a3b"
    export ANTHROPIC_DEFAULT_SONNET_MODEL="qwen4-35b-a3b"
    export ANTHROPIC_DEFAULT_HAIKU_MODEL="qwen4-35b-a3b"
    
    echo "Engine configured to max context tokens ($CLAUDE_CODE_MAX_CONTEXT_TOKENS) for model: $CLAUDE_MODEL"
    
    echo "DEBUG: lms load $CLAUDE_MODEL --gpu=max --context-length=$CLAUDE_CODE_MAX_CONTEXT_TOKENS"
   
    
    
    # start the LM Studio app with model and context settings
   lms daemon up
   lms load $CLAUDE_MODEL --gpu=max --context-length=$CLAUDE_CODE_MAX_CONTEXT_TOKENS
   lms server start --port 1234
   
echo "---> LM Studio is ready!"

    
echo "---> monitoring logs..."
    lms log stream --source server
    
end    
