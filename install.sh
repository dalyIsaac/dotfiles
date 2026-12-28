#!/bin/sh

# -e: exit on error
# -u: exit on unset variables
set -eu

MISE_VERSION="v2026.12.20"

# POSIX way to get script's dir: https://stackoverflow.com/a/29834779/12156188
script_dir="$(cd -P -- "$(dirname -- "$(command -v -- "$0")")" && pwd -P)"

mise="${HOME}/.local/bin/mise"
if [ ! -x "$mise" ]; then
  echo "Installing mise ${MISE_VERSION} to '${mise}'" >&2
  if command -v curl >/dev/null; then
    mise_install_script="$(curl -fsSL https://mise.run)"
  elif command -v wget >/dev/null; then
    mise_install_script="$(wget -qO- https://mise.run)"
  else
    echo "To install mise, you must have curl or wget installed." >&2
    exit 1
  fi
  printf '%s\n' "$mise_install_script" |
    MISE_VERSION="$MISE_VERSION" MISE_INSTALL_PATH="$mise" sh
fi

# The config refers to the dotfiles through ~/.dotfiles, wherever this repo is
if [ "$script_dir" != "$(cd -P -- "${HOME}/.dotfiles" 2>/dev/null && pwd -P)" ]; then
  if [ -e "${HOME}/.dotfiles" ] && [ ! -L "${HOME}/.dotfiles" ]; then
    echo "${HOME}/.dotfiles already exists. Move it, then run this again." >&2
    exit 1
  fi
  ln -sfn "$script_dir" "${HOME}/.dotfiles"
fi

# Use this repo's config and lockfile as the global mise config
mkdir -p "${HOME}/.config/mise"
for file in config.toml mise.lock; do
  target="${HOME}/.config/mise/${file}"
  if [ -e "$target" ] && [ ! -L "$target" ]; then
    mv "$target" "${target}.bak"
  fi
  ln -sfn "${HOME}/.dotfiles/mise/${file}" "$target"
done

# --force-dotfiles replaces existing files such as ~/.zshrc, keeping backups
exec "$mise" bootstrap --yes --force-dotfiles
