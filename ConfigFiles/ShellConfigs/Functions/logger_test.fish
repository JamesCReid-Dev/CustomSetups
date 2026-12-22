#!/usr/bin/env fish


set -g LOG_LEVEL 1


logger -t info "Starting deployment..."
logger warn "Disk usage is above 80%"
logger -t error "Failed to connect to database"
logger debug "Payload size: 4096 bytes"
logger trace "Entering loop iteration 1"

logger -t -c magenta -s bold warn "warning, warning, warning"