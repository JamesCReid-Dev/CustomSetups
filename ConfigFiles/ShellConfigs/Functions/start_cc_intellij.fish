#!/usr/bin/env fish

function start_cc_intellij

    echo "--->Initializing local BMAD Agent Environment..."
    
    # Verify LM Studio local server is active
    if ! nc -z localhost 1234 >/dev/null 2>&1
        echo " Error: LM Studio server is not running on port 1234."
        echo " Please open LM Studio, start the Local Server, and try again."
    end
    
    echo "->LM Studio Server detected on port 1234."

    # Verify IntelliJ IDEA Built-in REST API is responsive for the /ide hook
#    local ij_port=63342
#    if ! nc -z localhost $ij_port >/dev/null 2>&1
#        echo "-> Warning: IntelliJ Built-in Server not detected on port $ij_port."
#        echo "--> Ensure IntelliJ is open and Settings -> Build, Execution, Deployment -> Debugger -> Built-in server port is set to 63342."
#        return 1
#    else
#        echo "->IntelliJ IDE Sync Server detected on port $ij_port."
#    end

#    echo "->Booting Claude Code CLI with local IntelliJ bridge..."
    
    # 6. Execute with immediate IDE flag attachment
    # run claude protected
    # claude /ide
    # run claude wide open w/ full perms
#    claude --dangerously-skip-permissions /ide
end