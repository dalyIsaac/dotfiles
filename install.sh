#!/bin/sh

# -e: exit on error
# -u: exit on unset variables
set -eu

MISE_VERSION="v2026.12.22"

# POSIX way to get script's dir: https://stackoverflow.com/a/29834779/12156188
script_dir="$(cd -P -- "$(dirname -- "$(command -v -- "$0")")" && pwd -P)"

sudo=""
[ "$(id -u)" -eq 0 ] || sudo="sudo"

# mise's install script needs awk to verify the download
if ! command -v awk >/dev/null; then
  echo "Installing gawk, which provides awk" >&2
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

# VS Code needs OpenSSL 3 to verify extension signatures, and Fedora 45 ships
# OpenSSL 4: https://github.com/microsoft/vscode-remote-release/issues/11983
# shellcheck source=/dev/null
if [ "$(. /etc/os-release && echo "$ID $VERSION_ID")" = "fedora 45" ] &&
  ! rpm -q openssl3-libs >/dev/null 2>&1; then
  $sudo dnf install -y openssl3-libs
fi

package_installed() {
  if command -v dnf >/dev/null; then
    rpm -q "$1" >/dev/null 2>&1
  else
    dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'ok installed'
  fi
}

# Remove Docker, to use Podman instead. Its images and volumes stay on disk.
docker_packages=""
for package in docker.io docker-cli docker-ce docker-ce-cli moby-engine moby-cli; do
  ! package_installed "$package" ||
    docker_packages="${docker_packages} ${package}"
done
if [ -n "$docker_packages" ]; then
  echo "Removing Docker:${docker_packages}" >&2
  if command -v dnf >/dev/null; then
    # shellcheck disable=SC2086
    $sudo dnf remove -y $docker_packages
  else
    # shellcheck disable=SC2086
    $sudo apt-get remove -y $docker_packages
  fi
fi

# Docker Compose is what podman compose runs, and podman-docker provides a
# docker command that runs Podman. They are installed here rather than by mise
# bootstrap, to leave out the recommended Docker Engine, and to leave alone a
# copy of either that is already there, which the distro's package can conflict
# with. They go in one command, because Docker Compose on its own brings in
# Docker's CLI on Fedora.
compose_installed() {
  for dir in /usr/local/lib /usr/local/libexec /usr/lib /usr/libexec; do
    [ ! -x "${dir}/docker/cli-plugins/docker-compose" ] || return 0
  done
  return 1
}
packages=""
add_podman_docker=""
if ! command -v docker >/dev/null; then
  packages="podman-docker"
  add_podman_docker=1
fi
if ! compose_installed; then
  if command -v dnf >/dev/null; then
    packages="${packages} docker-compose"
  else
    packages="${packages} docker-compose-v2"
  fi
fi
if [ -n "$packages" ]; then
  if command -v dnf >/dev/null; then
    # shellcheck disable=SC2086
    $sudo dnf install -y $packages
  else
    $sudo apt-get update
    # shellcheck disable=SC2086
    $sudo apt-get install -y --no-install-recommends $packages
  fi
fi

# Stop the docker command announcing on every run that it runs Podman
if [ -n "$add_podman_docker" ]; then
  $sudo mkdir -p /etc/containers
  $sudo touch /etc/containers/nodocker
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

# Files that this script replaces are saved here, under their paths relative to
# the home directory. Only the latest backup of each is kept.
backup_dir="${XDG_STATE_HOME:-${HOME}/.local/state}/dotfiles/backups"
mkdir -p "${backup_dir}/.config/mise"

# Move a file from the home directory to the backup directory
back_up() {
  # A relative link would break in the backup directory, so make it absolute
  if [ -L "${HOME}/$1" ]; then
    link="$(readlink "${HOME}/$1")"
    case "$link" in
      /*) ;;
      *) ln -sfn "$(dirname "${HOME}/$1")/${link}" "${HOME}/$1" ;;
    esac
  fi
  mv -f "${HOME}/$1" "${backup_dir}/$1"
  echo "Your previous ~/$1 is saved as ${backup_dir}/$1" >&2
}

# Use this repo's config and lockfile as the global mise config
mkdir -p "${HOME}/.config/mise"
for file in config.toml mise.lock; do
  target="${HOME}/.config/mise/${file}"
  if [ -e "$target" ] && [ ! -L "$target" ]; then
    back_up ".config/mise/${file}"
  fi
  ln -sfn "${HOME}/.dotfiles/mise/${file}" "$target"
done

# zshrc sources this file, for settings that aren't kept in the dotfiles
[ -e "${HOME}/.zshrc.local" ] || [ -L "${HOME}/.zshrc.local" ] ||
  echo "# Settings for this machine only, sourced by ~/.zshrc" >"${HOME}/.zshrc.local"

# Link ~/.zshrc here, because mise would keep every backup of the file it
# replaces
zshrc="${HOME}/.zshrc"
if [ -d "$zshrc" ] && [ ! -L "$zshrc" ]; then
  echo "${zshrc} is a directory. Move it, then run this again." >&2
  exit 1
fi
if [ ! "$zshrc" -ef "${HOME}/.dotfiles/dotfiles/zshrc" ]; then
  if [ -f "$zshrc" ] || [ -L "$zshrc" ]; then
    back_up .zshrc
  fi
  ln -s "${HOME}/.dotfiles/dotfiles/zshrc" "$zshrc"
fi

# ~/.gitconfig is generated from a template, which mise overwrites without a
# backup, so keep a copy if this run changes it, even if the run fails
gitconfig="${HOME}/.gitconfig"
previous_gitconfig=""
copied=""
keep_gitconfig_backup() {
  [ -n "$previous_gitconfig" ] || return 0
  # An incomplete copy must not replace the last backup
  if [ -z "$copied" ] || cmp -s "$previous_gitconfig" "$gitconfig"; then
    rm -f "$previous_gitconfig"
  else
    mv -f "$previous_gitconfig" "${backup_dir}/.gitconfig"
    echo "Your previous ~/.gitconfig is saved as ${backup_dir}/.gitconfig" >&2
  fi
}
trap keep_gitconfig_backup EXIT
# Some shells, such as dash, skip the EXIT trap when a signal kills the script
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
if [ -f "$gitconfig" ]; then
  previous_gitconfig="$(mktemp "${backup_dir}/.gitconfig.XXXXXX")"
  cp "$gitconfig" "$previous_gitconfig"
  copied=1
fi

# --force-dotfiles replaces existing files that are in the way.
# --skip-dirty leaves a plugin with local changes as it is.
"$mise" bootstrap --yes --force-dotfiles --skip-dirty --skip user

# Without this, Podman's API tags an image that Docker Compose builds under
# docker.io, and Weka's dev container CLI can't find it. A drop-in file leaves
# containers.conf alone.
containers_dir="${XDG_CONFIG_HOME:-${HOME}/.config}/containers/containers.conf.d"
mkdir -p "$containers_dir"
printf '[engine]\ncompat_api_enforce_docker_hub = false\n' \
  >"${containers_dir}/50-dotfiles.conf"

# Docker Compose talks to Podman through its API socket. Without systemd, as in
# most containers, there is no service to start it.
if [ -d /run/systemd/system ]; then
  user_flag="--user"
  [ -n "$sudo" ] || user_flag=""
  # shellcheck disable=SC2086
  systemctl $user_flag enable --now podman.socket ||
    echo "Couldn't start the Podman socket, which podman compose needs." >&2
  # A running service only reads its config when it starts.
  # shellcheck disable=SC2086
  systemctl $user_flag try-restart podman.service ||
    echo "Couldn't restart the Podman service. Restart WSL to apply its config." >&2
fi

# Remove the link to Windows' gh that earlier versions of this config made.
# Scripts that run without mise activated would otherwise still find it.
gh_link="${HOME}/.local/bin/gh"
if [ -L "$gh_link" ] && [ "$(basename "$(readlink "$gh_link")")" = gh.exe ]; then
  rm "$gh_link"
fi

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
