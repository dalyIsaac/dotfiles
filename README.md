# dotfiles

zsh and git configuration, managed by [mise](https://mise.jdx.dev/). Targets:
devcontainers, and Ubuntu or Fedora on WSL.

> [`dotfiles/gitconfig.tera`](dotfiles/gitconfig.tera) hardcodes a name, email,
> signing key and Windows username. Change them before reuse.

## Components

| Component | Source | Version pinned in |
|---|---|---|
| mise | `mise.run` | `install.sh` |
| fzf | mise | `mise/config.toml`, `mise/mise.lock` |
| zsh | apt / dnf | unpinned |
| [Pure](https://github.com/sindresorhus/pure) | git | `mise/config.toml` |
| [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) | git | `mise/config.toml` |
| [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting) | git | `mise/config.toml` |

## Install

Requires `git` and `curl` or `wget`.

### Devcontainer

VS Code `settings.json`:

```jsonc
{
  "dotfiles.repository": "https://github.com/dalyisaac/dotfiles.git",
  "dev.containers.copyGitConfig": false
}
```

Commit signing uses the forwarded SSH agent. Load the key on the host.

### WSL / Linux

Use an interactive terminal; package installs and `chsh` may prompt for a password.

```shell
git clone https://github.com/dalyisaac/dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh
```

Open a new login session afterwards.

WSL signing requires 1Password for Windows 8.11.18+ with its
[SSH agent](https://developer.1password.com/docs/ssh/integrations/wsl/) enabled.

## Side effects

| Path | Effect | Previous file |
|---|---|---|
| `~/.zshrc` | symlink to `dotfiles/zshrc` | `~/.local/state/mise/dotfiles-backups/` |
| `~/.gitconfig` | rendered from template | `~/.gitconfig.bak.*`, if changed |
| `~/.config/mise/{config.toml,mise.lock}` | symlinks into the repo | `*.bak` |
| `~/.local/bin/mise` | installed or replaced to match the pin | none |
| `~/.dotfiles` | symlink to the repo, if cloned elsewhere | n/a |
| Login shell | set to zsh; failure is non-fatal | n/a |

## Usage

Apply latest:

```shell
git -C ~/.dotfiles pull
~/.dotfiles/install.sh
```

| Change | Steps |
|---|---|
| Add or bump a tool | edit `[tools]`, `mise lock --global`, `install.sh`, commit `mise.lock` |
| Bump a plugin | edit its `ref`, `install.sh` |
| Bump mise | edit `MISE_VERSION`, `install.sh` |
| Add a dotfile | add to `dotfiles/`, map it in `[dotfiles]`, `install.sh` |
| Edit `.zshrc` | edit in place (symlink), commit |
| Edit git config | edit `gitconfig.tera`, `install.sh` |

Changes made with `git config --global` are overwritten on the next install.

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
