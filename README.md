# dotfiles

zsh and git configuration, managed by [mise](https://mise.jdx.dev/). Targets
Ubuntu, or Fedora 42 or later, on WSL and dev containers.

Installs zsh with the Pure prompt, autosuggestions and syntax highlighting, plus
fzf, the GitHub CLI (`gh`), Node.js, Podman and Docker Compose, and configures git to sign commits with
an SSH key and to log in to GitHub through `gh`. On Fedora, also
installs what [Weka](https://github.com/dalyIsaac/weka)'s tests need: `make`, a
C++ compiler, Python, `script`, fish, `which`, `ps` and `pgrep`. On Fedora 45,
also installs OpenSSL 3, which VS Code needs to verify extension signatures.

## Install

Requires `git` and `curl` or `wget`. To install `git`:

```shell
sudo apt update && sudo apt install git # Ubuntu
sudo dnf install git                    # Fedora
```

Use an interactive terminal; package installs and `chsh` may prompt for a password.

```shell
git clone https://github.com/dalyisaac/dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh
```

Open a new terminal to start using zsh.

Run Compose files with `podman compose`, which uses Docker Compose. It connects
to the Podman socket, which `install.sh` enables where systemd is running.
Without systemd, as in most dev containers, run
`podman system service --time=0 &` first.

The `docker` command runs Podman, through the `podman-docker` package.
`install.sh` removes Docker's packages first, leaving its images and volumes on
disk. It leaves alone a `docker` command that none of those packages provide.

Outside dev containers and Codespaces, git gets its `github.com` and
`gist.github.com` logins from `gh`, so run `gh auth login` before using HTTPS
remotes. Git doesn't use the Windows credential manager. Other hosts have no
credential helper.

[`gh`](https://cli.github.com) runs inside WSL or the dev container, not on
Windows. On WSL, run `gh auth login` once, and in a dev container, again after a
rebuild. Codespaces is normally logged in already, through `GITHUB_TOKEN`. Without
a keyring, `gh auth login` stores the token as plain text in
`~/.config/gh/hosts.yml`.

WSL signing requires 1Password for Windows 8.11.18+ with its
[SSH agent](https://developer.1password.com/docs/ssh/integrations/wsl/) enabled.

## Side effects

| Path | Effect | Previous file |
|---|---|---|
| `~/.zshrc` | symlink to `dotfiles/zshrc` | `.zshrc` in the backup directory |
| `~/.zshrc.local` | created, if missing | kept |
| `~/.gitconfig` | rendered from template | `.gitconfig` in the backup directory, if changed |
| `~/.config/mise/{config.toml,mise.lock}` | symlinks into the repo | `.config/mise/` in the backup directory |
| `~/.local/bin/mise` | installed or replaced to match the pin | none |
| `~/.local/bin/gh` | removed, if it links to `gh.exe` | none |
| Docker packages | removed | images and volumes stay in `/var/lib/docker` |
| `/etc/containers/nodocker` | created when `podman-docker` is installed | n/a |
| `podman.socket` | enabled, if systemd is running | n/a |
| `podman.service` | restarted, if it's running | n/a |
| `~/.config/containers/containers.conf.d/50-dotfiles.conf` | written | overwritten |
| `~/.dotfiles` | symlink to the repo, if cloned elsewhere | n/a |
| Login shell | set to zsh; failure is non-fatal | n/a |

The backup directory is `~/.local/state/dotfiles/backups/`, or under
`$XDG_STATE_HOME` if that's set. It keeps only the latest backup of each file.

## Updating a machine

```shell
git -C ~/.dotfiles fetch
git -C ~/.dotfiles pull
~/.dotfiles/install.sh
```

## Changing the setup

Edit the files in `~/.dotfiles`, apply them as described below, then commit and
push.

### Shell config

Edit `dotfiles/zshrc`. `~/.zshrc` is a symlink to it, so new shells pick up the
change.

Put settings for one machine in `~/.zshrc.local`, which isn't part of this repo.
`install.sh` creates it if it's missing, and `dotfiles/zshrc` sources it.

### Git config

Edit `dotfiles/gitconfig.tera`, then run `install.sh`. `~/.gitconfig` is
generated from this file, so anything set with `git config --global` is lost on
the next install.

### Tool versions

To add a tool or change its version:

1. Edit `[tools]` in `mise/config.toml`.
2. Run `mise lock --global` to update `mise/mise.lock`.
3. Run `install.sh`.
4. Commit both files.

### zsh plugins

Change the plugin's `ref` in `mise/config.toml`, then run `install.sh`.

### mise

Change `MISE_VERSION` in `install.sh`, then run it.

### New dotfiles

Add the file to `dotfiles/` and map it in `mise/config.toml`, then run
`install.sh`:

```toml
[dotfiles]
"~/.vimrc" = { source = "~/.dotfiles/dotfiles/vimrc" }
```

## Updates

[Renovate](https://docs.renovatebot.com/) opens pull requests for new versions of
the tools, zsh plugins, mise and CI dependencies. It needs the
[Renovate app](https://github.com/apps/renovate) installed on the repository.

## Key bindings

| Key | Action |
|---|---|
| `Ctrl-R` | history search |
| `Ctrl-T` | file search |
| `Ctrl-Left` / `Ctrl-Right` | move by word, stopping at punctuation as VS Code does |
| `Ctrl-Backspace` | delete previous word, likewise |
| `Ctrl-Delete` | delete next word, likewise |
| `**<Tab>` | fuzzy completion |
| `Up` / `Down` | prefix history search |
| `Right` | accept suggestion |

## Troubleshooting

| Symptom | Fix |
|---|---|
| Terminal opens bash | new login session; in VS Code set `terminal.integrated.defaultProfile.linux` to `zsh`; or `chsh -s "$(command -v zsh)"` |
| Prompt or plugin missing | rerun `install.sh`, check for clone warnings |
| Plugin not updating | local changes under `~/.zsh/<plugin>`; it is skipped |
| Commit signing fails | check the agent: `ssh-add -l` (WSL: `ssh-add.exe -l`) |

## CI

[`ci.yaml`](.github/workflows/ci.yaml) installs in the
`devcontainers/base:ubuntu` and `fedora:45` images, checks the shell, login
shell and git config, then reinstalls. The Ubuntu job runs as a codespace, so it
expects no Windows signing program or credential helper; the Fedora job expects
both. WSL, logins and commit signing are not covered.
