#!/usr/bin/env fish

function start_cc_intellij

    clear
    logger info "Verifying LM Studio service is running with a model loaded..."
    
		# Check if the server is running
    set -l status_json (lms server status --json --quiet 2>/dev/null)
    set -l is_running (echo "$status_json" | jq -r '.running // false')

    if test "$is_running" != "true"
        logger error "LM Studio service is NOT running." >&2
        return 1
    else
        logger info "LM Studio service is running!"
    end    
    
    set -l ps_json (lms ps --json 2>/dev/null)
    set -l model_count (echo "$ps_json" | jq 'length // 0')

    if test "$model_count" -eq 0
        set -l port (echo "$status_json" | jq -r '.port // $CLAUDE_IDE_PORT')
        logger error "LM Studio server is running on port $port, but NO models are loaded." >&2
        return 1
    else
        logger info "LM Studio model loaded and is ready!"
    end

    # Verify IntelliJ IDEA Built-in REST API is responsive for the /ide hook
    set -l studioHost "localhost"
    
    logger debug "studioHost = $studioHost"
    logger debug "CLAUDE_IDE_PORT = $CLAUDE_IDE_PORT"
    
    if not nc -z $studioHost $CLAUDE_IDE_PORT >/dev/null 2>&1
        logger error "IntelliJ Built-in server NOT detected on port $CLAUDE_IDE_PORT."
        logger error "Ensure IntelliJ is open and Settings -> Build, Execution, Deployment -> Debugger -> Built-in server port is set to $CLAUDE_IDE_PORT."
        return 1
    else
        logger info "IntelliJ IDE Sync Server detected on port $CLAUDE_IDE_PORT. and environment is ready!"
    end

    logger info "Starting Claude Code CLI with local IntelliJ bridge..."
    
    # set the IDE flag via argument
    set -gx CLAUDE_CODE_AUTO_CONNECT_IDE true
    # TODO: figure a way to make interactive with claude code option for protected or full open
    # Execute with IDE flag attachment
    # run claude protected
    claude
    # run claude wide open w/ full perms
    # claude --dangerously-skip-permissions
end