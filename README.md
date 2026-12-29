# dotfiles

My shell and git setup, managed with [mise](https://mise.jdx.dev/). It's built
for devcontainers and for Ubuntu on WSL.

The git config has my name, email, signing key and Windows username in it. If
you're not me, change [`dotfiles/gitconfig.tera`](dotfiles/gitconfig.tera) first.

## What you get

- **zsh**, set as the login shell
- **[Pure](https://github.com/sindresorhus/pure)** prompt
- **[fzf](https://github.com/junegunn/fzf)** for history and file search
- **[zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)** and
  **[zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)**
- **git** set up to sign commits with an SSH key

## Install

### Devcontainers

Add this to your VS Code settings. New devcontainers then run `install.sh` for
you.

```jsonc
{
  "dotfiles.repository": "https://github.com/dalyisaac/dotfiles.git",
  "dev.containers.copyGitConfig": false
}
```

Commit signing uses your SSH agent, so the key needs to be loaded in an agent
that VS Code can forward into the container.

### WSL and Linux

You need `git`, and `curl` or `wget`. Run this in an interactive terminal, as it
may ask for your password to install zsh or change your login shell:

```shell
git clone https://github.com/dalyisaac/dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh
```

Then open a new terminal.

On WSL, commit signing needs [1Password's SSH
agent](https://developer.1password.com/docs/ssh/integrations/wsl/) and 1Password
for Windows 8.11.18 or later.

### What the install changes

- `~/.zshrc` becomes a link to [`dotfiles/zshrc`](dotfiles/zshrc). An existing
  file is backed up in `~/.local/state/mise/dotfiles-backups/`.
- `~/.gitconfig` is generated from a template. If the install changes an existing
  one, it's first copied to `~/.gitconfig.bak.*`.
- `~/.config/mise/config.toml` and `mise.lock` become links into this repo.
  Existing files are renamed to `*.bak`.
- mise is installed to `~/.local/bin`, or replaced if it isn't the pinned
  version.

## Keys

| Key | Action |
|---|---|
| `Ctrl-R` | search history |
| `Ctrl-T` | find a file and insert its path |
| `**` then `Tab` | fuzzy completion |
| `Up` / `Down` | history that starts with what you've typed |
| `Right` | accept the greyed-out suggestion |

## Making changes

| File | Holds |
|---|---|
| [`mise/config.toml`](mise/config.toml) | tools, system packages, zsh plugins and which dotfiles go where |
| [`mise/mise.lock`](mise/mise.lock) | download links and checksums for tools |
| [`dotfiles/`](dotfiles) | the dotfiles themselves |
| [`install.sh`](install.sh) | installs mise, then applies everything |

Edits to `~/.zshrc` change the repo directly, so commit them when you're happy.
Don't edit `~/.gitconfig`, or use `git config --global`: the next install
replaces it. Edit the template instead.

To get the latest changes on a machine, or to apply your own:

```shell
git -C ~/.dotfiles pull
~/.dotfiles/install.sh
```

### Versions

- **A tool:** change it under `[tools]`, run `mise lock --global`, then run
  `install.sh`. Commit `mise.lock` along with the config.
- **A zsh plugin:** change its `ref`, then run `install.sh`.
- **mise:** change `MISE_VERSION` in `install.sh`, then run it.

### Adding things

- **A tool:** add it under `[tools]` and follow the steps for a tool above.
- **A dotfile:** put the file in `dotfiles/`, add a line under `[dotfiles]`, then
  run `install.sh`.

## Troubleshooting

- **The terminal still opens bash.** Open a new login session. In VS Code, set
  `"terminal.integrated.defaultProfile.linux": "zsh"`. To change the shell by
  hand, run `chsh -s "$(command -v zsh)"`.
- **The prompt or a plugin is missing.** Its download may have failed. Run
  `install.sh` again and look for warnings.
- **A plugin doesn't update.** It's skipped if its folder under `~/.zsh` has
  local changes.
- **Commits fail to sign.** Check that your SSH agent has the key, with
  `ssh-add -l` (`ssh-add.exe -l` on WSL).

## CI

[CI](.github/workflows/ci.yaml) runs the install in Microsoft's Ubuntu
devcontainer image, checks that the shell loads, then installs again. It doesn't
cover WSL or commit signing.
