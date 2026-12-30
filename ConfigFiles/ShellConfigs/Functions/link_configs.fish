#!/usr/bin/env fish

function link_configs --description "Link all configuration files from source directory to destination locations"
    # Default log level
    set -q LOG_LEVEL; or set -g LOG_LEVEL 3

    # ---------------------------------------------------
    #     Step 0: Parse arguments
    # ---------------------------------------------------
    set -g _dry_run 0
    set -g _force 0
    set -g _source ""

    set -l remaining $argv
    for _arg in $argv
        switch "$_arg"
            case '--dry-run' '-n'
                set -g _dry_run 1
                set remaining (string match -v -- '--dry-run' (string match -v -v -- '-n' $remaining))
            case '--force' '-f'
                set -g _force 1
                set remaining (string match -v -- '--force' (string match -v -v -- '-f' $remaining))
        end
    end

    # Get source directory
    if test (count $remaining) -ge 1
        set _source $remaining[1]
    else
        echo -e "(set_color red)[ERROR]  Source directory required."
        echo "Usage: link_configs [OPTIONS] <source_dir>"
        echo ""
        echo "Options:"
        echo "  --dry-run, -n   Show what would be linked without creating symlinks"
        echo "  --force, -f     Overwrite existing config files (backup not kept)"
        return 1
    end

    # Resolve source to absolute path
    if not string match -qr '^/' -- "$_source"
        set _source (realpath -- "$_source" 2>/dev/null; or echo "$_source")
    end

    # Verify source directory exists
    if not test -d "$_source"
        echo -e "(set_color red)[ERROR]  Source directory does not exist: $_source"
        return 1
    end

    # ---------------------------------------------------
    #     Step 0.5: Source logger (if available)
    # ---------------------------------------------------
    set -f logger_file (dirname (status filename))/logger.fish
    if test -f "$logger_file"
        source "$logger_file"
    end

    # Fallback logger if logger.fish not available
    if not type -q logger
        function logger
            set -l msg $argv
            set -l level "INFO"
            set -l color "cyan"
            if test (count $msg) -ge 1
                switch (string lower -- $msg[1])
                    case error err
                        set level "ERROR"
                        set color "red"
                        set msg $msg[2..-1]
                    case warn warning
                        set level "WARN"
                        set color "yellow"
                        set msg $msg[2..-1]
                    case debug dbg
                        set level "DEBUG"
                        set color "green"
                        set msg $msg[2..-1]
                end
            end
            set -l badge (set_color $color)"[$level]"(set_color normal)
            if test $level = "ERROR" -o $level = "WARN"
                echo -e "$badge $msg" >&2
            else
                echo -e "$badge $msg"
            end
        end
    end

    # ---------------------------------------------------
    #     Step 1: Define config mappings
    # ---------------------------------------------------
    # Format: source_path|dest_path|type
    # type: "file" = symlink a single file
    #       "dir"  = symlink an entire directory
    set -g _config_mappings
    set -a _config_mappings "$_source/TerminalConfigs/config.ghostty|~/.config/ghostty/config|file"
    set -a _config_mappings "$_source/ShellConfigs/fish/config.fish|~/.config/fish/config.fish|file"
    set -a _config_mappings "$_source/ShellConfigs/Functions|~/.config/fish/functions|dir"
    set -a _config_mappings "$_source/ShellConfigs/Aliases/command_aliases.json|~/.config/fish/command_aliases.json|file"
    set -a _config_mappings "$_source/ShellConfigs/Aliases/fish_alias_helper.fish|~/.config/fish/fish_alias_helper.fish|file"
    set -a _config_mappings "$_source/ShellConfigs/Menus|~/.config/fish/menus|dir"
    set -a _config_mappings "$_source/Prompts/starship/starship.toml|~/.config/starship.toml|file"

    set -g _success_count 0
    set -g _fail_count 0
    set -g _skip_count 0

    # ---------------------------------------------------
    #     Step 2: Create destination directories
    # ---------------------------------------------------
    logger info "Preparing destination directories..."

    set -f _dest_dirs
    for _line in $_config_mappings
        set -f _col2 (string split '|' -- "$_line")[2]
        set -a _dest_dirs $_col2
    end
    set -f _dest_dirs (string replace '~' "$HOME" -- $_dest_dirs | uniq)
    for _dir in $_dest_dirs
        set -f _real_dir (string replace '~' "$HOME" -- "$_dir")
        set -f _parent_dir (dirname "$_real_dir")
        if test -d "$_parent_dir"
            if not test -d "$_real_dir"
                if test $_dry_run -eq 1
                    logger info "  [DRY] Would create directory: $_parent_dir"
                else
                    mkdir -p "$_parent_dir"
                    logger info "  Created directory: $_parent_dir"
                end
            end
        else
            logger error "  Parent directory does not exist: $_parent_dir"
            set _fail_count (math $_fail_count + 1)
            return 1
        end
    end


    # ---------------------------------------------------
    #     Step 3: Link each config file/directory
    # ---------------------------------------------------
    logger info "Linking configuration files..."

    for _mapping in $_config_mappings
        set -f _src (string split '|' -- "$_mapping")[1]
        set -f _dest (string split '|' -- "$_mapping")[2]
        set -f _type (string split '|' -- "$_mapping")[3]

        set -f _real_src (string replace '~' "$HOME" -- "$_src")
        set -f _real_dest (string replace '~' "$HOME" -- "$_dest")

        # Verify source exists
        if not test -e "$_real_src"
            logger error "  Source not found: $_real_src"
            set _fail_count (math $_fail_count + 1)
            continue
        end

        # Check if destination already exists
        if test -e "$_real_dest"
            # Check if it's already a symlink pointing to the correct source
            if test -L "$_real_dest"
                set -f _current_target (readlink "$_real_dest")
                if test "$_current_target" = "$_real_src"
                    logger info "  Already linked: $_real_dest -> $_real_src"
                    set _skip_count (math $_skip_count + 1)
                    continue
                end
            end

            # Destination exists but is not our symlink
            if test $_force -eq 1
                if test $_dry_run -eq 1
                    logger info "  [DRY] Would overwrite: $_real_dest"
                    set _success_count (math $_success_count + 1)
                else
                    rm -rf "$_real_dest"
                    logger info "  Removed existing: $_real_dest"
                end
            else
                # Prompt user (if not dry-run and interactive)
                if test $_dry_run -eq 0
                    read -P "  $_real_dest already exists. Overwrite? [y/N]: " _confirm
                    if not string match -qi 'y' -- "$_confirm"
                        logger warn "  Skipped: $_real_dest"
                        set _skip_count (math $_skip_count + 1)
                        continue
                    end
                else
                    # Dry-run: would overwrite
                    logger info "  [DRY] Would overwrite (not our symlink): $_real_dest"
                    set _success_count (math $_success_count + 1)
                    continue
                end
            end
        end

        # Create the symlink
        if test $_dry_run -eq 1
            if test $_type = "dir"
                logger info "  [DRY] Would link directory: $_real_dest -> $_real_src"
            else
                logger info "  [DRY] Would link file: $_real_dest -> $_real_src"
            end
            set _success_count (math $_success_count + 1)
        else
            if test $_type = "dir"
                # Link entire directory
                ln -sfn "$_real_src" "$_real_dest"
                if test $status -eq 0
                    logger info "  Linked directory: $_real_dest -> $_real_src"
                    set _success_count (math $_success_count + 1)
                else
                    logger error "  Failed to link directory: $_real_dest"
                    set _fail_count (math $_fail_count + 1)
                end
            else
                # Link single file
                ln -sfn "$_real_src" "$_real_dest"
                if test $status -eq 0
                    logger info "  Linked file: $_real_dest -> $_real_src"
                    set _success_count (math $_success_count + 1)
                else
                    logger error "  Failed to link file: $_real_dest"
                    set _fail_count (math $_fail_count + 1)
                end
            end
        end
    end


    # ---------------------------------------------------
    #     Step 4: Summary
    # ---------------------------------------------------
    logger info "================================================"
    logger info "  Summary:"
    if test $_dry_run -eq 1
        logger info "  Mode: DRY RUN (no files were linked)"
    end
    logger info "  Linked:  $_success_count"
    logger info "  Skipped: $_skip_count"
    if test $_fail_count -gt 0
        logger error "  Failed:  $_fail_count"
        return 1
    else
        logger info "  Failed:  $_fail_count"
        logger info "================================================"
        logger info "Setup complete. Restart your terminal or run 'source ~/.config/fish/config.fish' to apply."
        return 0
    end
end
