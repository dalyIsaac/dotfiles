# dotfiles

zsh and git configuration, managed by [mise](https://mise.jdx.dev/). Targets:
devcontainers, and Ubuntu or Fedora on WSL.

## Install

Requires `git` and `curl` or `wget`.

Use an interactive terminal; package installs and `chsh` may prompt for a password.

```shell
git clone https://github.com/dalyisaac/dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh
```

Open a new login session afterwards.

WSL signing requires 1Password for Windows 8.11.18+ with its
[SSH agent](https://developer.1password.com/docs/ssh/integrations/wsl/) enabled.

## Components

| Component | Source | Version pinned in |
|---|---|---|
| mise | `mise.run` | `install.sh` |
| fzf | mise | `mise/config.toml`, `mise/mise.lock` |
| zsh | apt / dnf | unpinned |
| [Pure](https://github.com/sindresorhus/pure) | git | `mise/config.toml` |
| [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) | git | `mise/config.toml` |
| [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting) | git | `mise/config.toml` |

## Side effects

| Path | Effect | Previous file |
|---|---|---|
| `~/.zshrc` | symlink to `dotfiles/zshrc` | `~/.local/state/mise/dotfiles-backups/` |
| `~/.gitconfig` | rendered from template | `~/.gitconfig.bak.*`, if changed |
| `~/.config/mise/{config.toml,mise.lock}` | symlinks into the repo | `*.bak` |
| `~/.local/bin/mise` | installed or replaced to match the pin | none |
| `~/.dotfiles` | symlink to the repo, if cloned elsewhere | n/a |
| Login shell | set to zsh; failure is non-fatal | n/a |

## Updating a machine

```shell
git -C ~/.dotfiles pull
~/.dotfiles/install.sh
```

## Changing the setup

Edit the files in `~/.dotfiles`, apply them as described below, then commit and
push.

### Shell config

Edit `dotfiles/zshrc`. `~/.zshrc` is a symlink to it, so new shells pick up the
change.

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

## Key bindings

| Key | Action |
|---|---|
| `Ctrl-R` | history search |
| `Ctrl-T` | file search |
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
`devcontainers/base:ubuntu` and `fedora:44` images, checks the shell and login
shell (plus git config on Ubuntu), then reinstalls. WSL and commit signing are not covered.
