#!/bin/sh

# -e: exit on error
# -u: exit on unset variables
set -eu

MISE_VERSION="v2026.12.21"

# POSIX way to get script's dir: https://stackoverflow.com/a/29834779/12156188
script_dir="$(cd -P -- "$(dirname -- "$(command -v -- "$0")")" && pwd -P)"

# mise's install script needs awk to verify the download
if ! command -v awk >/dev/null; then
  echo "Installing gawk, which provides awk" >&2
  sudo=""
  [ "$(id -u)" -eq 0 ] || sudo="sudo"
  if command -v dnf >/dev/null; then
    $sudo dnf install -y gawk
  elif command -v apt-get >/dev/null; then
    $sudo apt-get update
    $sudo apt-get install -y gawk
  else
    echo "To install mise, you must have awk installed." >&2
    exit 1
  fi
fi

mise="${HOME}/.local/bin/mise"
installed=""
if [ -x "$mise" ]; then
  installed="$("$mise" --version 2>/dev/null | awk 'END { print $1 }')"
fi

# Install mise, or replace a copy that doesn't match the pinned version
if [ "$installed" != "${MISE_VERSION#v}" ]; then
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

# ~/.gitconfig is generated from a template, which mise overwrites without a
# backup, so keep a copy if this run changes it, even if the run fails
gitconfig="${HOME}/.gitconfig"
backup=""
report_backup() {
  [ -n "$backup" ] || return 0
  if cmp -s "$backup" "$gitconfig"; then
    rm -f "$backup"
  else
    echo "Your previous ~/.gitconfig is saved as ${backup}" >&2
  fi
}
trap report_backup EXIT
if [ -f "$gitconfig" ]; then
  backup="$(mktemp "${gitconfig}.bak.XXXXXX")"
  cp "$gitconfig" "$backup"
fi

# --force-dotfiles replaces existing files such as ~/.zshrc, keeping backups.
# --skip-dirty leaves a plugin with local changes as it is.
"$mise" bootstrap --yes --force-dotfiles --skip-dirty --skip user

# Changing the login shell can need a password, so only do it if it isn't zsh
# already, and don't treat a failure as fatal
login_shell="$(getent passwd "$(id -un)" 2>/dev/null | cut -d: -f7)"
case "${login_shell:-${SHELL:-}}" in
  */zsh) ;;
  *)
    "$mise" bootstrap user apply --yes ||
      echo "Couldn't change the login shell. Run: chsh -s \"\$(command -v zsh)\"" >&2
    ;;
esac

# On WSL, give gh its own login, separate from Windows'. Disabling prompts stops
# gh offering to replace git's credential helper.
if [ -n "${WSL_DISTRO_NAME:-}" ] &&
  ! "$mise" exec -- gh auth token --hostname github.com >/dev/null 2>&1; then
  if [ -t 0 ]; then
    echo "Logging gh in" >&2
    GH_PROMPT_DISABLED=1 "$mise" exec -- \
      gh auth login --hostname github.com --git-protocol https --web ||
      echo "Couldn't log gh in. Run: gh auth login" >&2
  else
    echo "To log gh in, run: gh auth login" >&2
  fi
fi
