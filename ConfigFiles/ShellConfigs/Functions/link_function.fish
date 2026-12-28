#!/usr/bin/env fish

function link_function

    clear
    logger info "Starting new project creation..."
    
    
    set -g functionCodeDir "/Users/jcreid/Documents/CustomSetups/ConfigFiles/ShellConfigs/Functions"
    set -g functionLinkDir "~/.config/fish/functions"
    
    if not set -q argv[1]
        logger error "function name not passed as argument..."
        return 1
    else
        set -g functionName $argv[1]
        logger debug "functionName is set to $functionName" 
    end
    
    logger debug "running ln -s $functionCodeDir/$functionName $functionLinkDir/$functionName ..."
    cd ~/.config/fish/functions
    logger debug "ln -s $functionCodeDir/$functionName $functionName"
    ln -s $functionCodeDir/$functionName $functionName
    if test $status -ne 0
        logger -t error "Function links not created, please verify"
        return 1
    else
        logger -t info "Function linked and is ready!"
        cd -
    end
    
end