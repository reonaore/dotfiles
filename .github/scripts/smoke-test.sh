#!/usr/bin/env bash

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "Checking interactive Zsh configuration"
zsh -ic 'source "$1"' zsh "$script_dir/test-zsh.zsh"

nvim_config="$HOME/.config/nvim"
nvim_assert="$script_dir/nvim-assert.lua"
tmux_config="$HOME/.config/tmux/tmux.conf"

for required_file in \
  "$nvim_config/init.lua" \
  "$nvim_config/lazy-lock.json" \
  "$nvim_config/lua/autocmds.lua"; do
  if [ ! -f "$required_file" ]; then
    echo "Missing Neovim bootstrap file: $required_file" >&2
    exit 1
  fi
done

bootstrap_config=$(mktemp -d)
socket_name="dotfiles-ci-$$"
cleanup() {
  rm -rf "$bootstrap_config"
  tmux -L "$socket_name" kill-server >/dev/null 2>&1 || true
}
trap cleanup EXIT

# Lazy can rewrite its lockfile while installing plugins on the first launch.
cp -R "$nvim_config" "$bootstrap_config/nvim"
echo "Bootstrapping Neovim plugins with a temporary configuration"
mise exec -- env XDG_CONFIG_HOME="$bootstrap_config" nvim --headless "+luafile $nvim_assert"

echo "Restoring locked Neovim plugins"
mise exec -- nvim --headless "+Lazy! restore" "+luafile $nvim_assert"

echo "Checking a second headless Neovim startup"
mise exec -- nvim --headless "+luafile $nvim_assert"

if grep -nE '@plugin|TMUX_PLUGIN_MANAGER_PATH|tmux/plugins/|/tpm' "$tmux_config"; then
  echo "Unexpected tmux plugin configuration" >&2
  exit 1
fi

echo "Starting tmux with the installed configuration"
tmux -L "$socket_name" -f "$tmux_config" new-session -d -s smoke
tmux -L "$socket_name" has-session -t smoke
tmux -L "$socket_name" source-file "$tmux_config"

if [[ "$(tmux -L "$socket_name" show-options -gv prefix)" != "C-t" ]]; then
  echo "Expected Ctrl-t as the tmux prefix" >&2
  exit 1
fi
if ! tmux -L "$socket_name" list-keys -T prefix f | grep -F 'choose-tree -w'; then
  echo "Expected the native tmux window chooser on prefix f" >&2
  exit 1
fi
