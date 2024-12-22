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

# Install oh-my-zsh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
clone_or_pull https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
clone_or_pull https://github.com/zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting

# Install starship
curl -sS https://starship.rs/install.sh | sh -s -- -y
