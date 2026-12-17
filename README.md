# How to apply

## macOS

Run this from Terminal.

```bash
bootstrap=$(curl -fsSL https://raw.githubusercontent.com/reonaore/dotfiles/main/bootstrap-macos.sh) &&
  /bin/bash -c "$bootstrap"
```

If Apple opens the Command Line Tools installer, finish the installation and
rerun the same command. When Homebrew is missing on Apple Silicon, setup runs
the official Homebrew installer and may prompt for your password. Intel Macs
require an existing Homebrew installation.

## Linux

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply reonaore
```

or if curl is not available and wget is available

```bash
sh -c "$(wget -qO- get.chezmoi.io)" -- init --apply reonaore
```

# After applying

```bash
chsh -s "$(which zsh)"
```

Restart the terminal (or run `exec zsh`) to load the configuration from
`$ZDOTDIR`.

## Zsh

This configuration uses no Zsh plugins. Zsh provides native vi
editing and completion. In insert mode, Ctrl-P recalls the previous command
and Ctrl-N moves forward through history to the line you were editing.
Up and Down search by prefix. Use Ctrl-R for fuzzy history search and Ctrl-U
for recent directories.

The cursor is a vertical bar in vi insert mode and a block in command mode.
In vi insert mode, typing at the end of the line shows a gray suggestion from
the most recent matching history entry. Press Ctrl-E or Right Arrow to accept
it without running the command, or Esc to dismiss it and enter vi command mode.
With no suggestion, Ctrl-E moves to the end of the line.

The Git prompt shows the branch or detached commit, with `*` for unstaged
changes, `+` for staged changes, `$` for a stash, and `%` for untracked files.
Upstream status uses `=` when synchronized and `↑` or `↓` with commit counts
when ahead or behind.

### Migrating from Zinit

Run `chezmoi apply` and restart Zsh with `exec zsh`. Check any custom
`$ZDOTDIR/profile` for references to Zinit or removed Oh My Zsh aliases.
After verifying the new shell, you can remove the unused `$ZDOTDIR/zinit`
file and `~/.local/share/zinit` directory if no other configuration uses them.
