# dotfiles

Dotfiles and tool versions managed with [mise](https://mise.jdx.dev/).

To install, run:

```shell
git clone https://github.com/dalyisaac/dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh
```

This replaces existing files such as `~/.zshrc`, keeping backups, and makes zsh
your login shell, which may ask for your password. An existing `~/.gitconfig` is
copied to `~/.gitconfig.bak.*` if the install changes it. Running
`mise bootstrap` yourself overwrites it without a copy.
Add `--skip user` when you run it, to leave your login shell alone.

- `mise/config.toml` lists the tools, system packages, zsh plugins and dotfiles.
- `mise/mise.lock` records the exact download and checksum of each tool.
- `dotfiles/` holds the files themselves.

To change a tool's version, edit `mise/config.toml`, run `mise lock --global`,
then `mise install`. To change a plugin's version, edit its `ref` and run
`mise bootstrap --skip user`.

To upgrade mise itself, change `MISE_VERSION` in `install.sh` and run it again.

To use in a devcontainer, add the following to your vscode's settings:

```jsonc
{
  "dotfiles.repository": "https://github.com/dalyisaac/dotfiles.git",
  "dev.containers.copyGitConfig": false
}
```
