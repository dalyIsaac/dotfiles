#!/bin/sh

# Function to clone or pull a git repository
clone_or_pull() {
    local repo_url=$1
    local target_dir=$2

    if [ ! -d "$target_dir" ]; then
        git clone --depth 1 "$repo_url" "$target_dir"
    else
        cd "$target_dir"
        git pull
        cd - > /dev/null
    fi
}

# Install fzf
clone_or_pull https://github.com/junegunn/fzf.git ~/.fzf
~/.fzf/install --all
