# dotfiles

[chezmoi](https://www.chezmoi.io/) managed dotfiles.

To install, run:

```shell
$GITHUB_USERNAME=dalyisaac
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply $GITHUB_USERNAME
```

To use in a devcontainer, add the following to your vscode's settings:

```jsonc
{
  "dotfiles.repository": "https://github.com/dalyisaac/dotfiles.git",
  "dev.containers.copyGitConfig": false
}
```
