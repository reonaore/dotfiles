# Run via zsh -ic so the applied interactive configuration is loaded.
setopt err_exit pipe_fail

expect() {
  if [[ $1 != "$2" ]]; then
    print -u2 -r -- "Expected '$2', got '$1'"
    exit 1
  fi
}

expect "${+functions[zinit]}" 0
expect "${+functions[_zsh_autosuggest_start]}" 1
expect "${_comps[git]}" _git
expect "$(bindkey -lL main)" 'bindkey -A viins main'
expect "$(bindkey -M viins '^R')" '"^R" fzf-history-selection'
expect "$(bindkey -M viins '^U')" '"^U" fzf-cdr'
expect "$(bindkey -M viins '^[[A')" '"^[[A" history-beginning-search-backward'
expect "$(bindkey -M viins '^[[B')" '"^[[B" history-beginning-search-forward'
expect "$aliases[gst]" 'git status'
for helper in gsw ghub gi find_in_files; do
  expect "${+functions[$helper]}" 1
done

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd "$work"
git init -q -b main repo
cd repo
git config user.name Test
git config user.email test@example.invalid
print initial > tracked
git add tracked
git commit -qm initial
expect "$(_git_prompt_status)" '(main)'
print staged >> tracked
git add tracked
print dirty >> tracked
touch other
expect "$(_git_prompt_status)" '(main *+%)'
git stash push -qu
expect "$(_git_prompt_status)" '(main $)'
git stash clear
git branch base
git branch --set-upstream-to=base >/dev/null
git commit --allow-empty -qm ahead
expect "$(_git_prompt_status)" '(main ↑1)'
# Simulate the fzf-tmux selection and cancellation without requiring a TTY.
fzf-tmux() { cat >/dev/null; return 130; }
if gsw; then
  print -u2 'gsw should return on cancellation'
  exit 1
fi
expect "$(git branch --show-current)" main
fzf-tmux() { command grep -x base; }
gsw
expect "$(git branch --show-current)" base
unfunction fzf-tmux
git branch --set-upstream-to=main >/dev/null
expect "$(_git_prompt_status)" '(base ↓1)'
git switch -q --detach
expect "$(_git_prompt_status)" "($(git rev-parse HEAD | cut -c1-7))"

# Drive the ZLE callback explicitly since -c has no interactive event loop.
git switch -qc 'test%F'
_precmd_async_git
_precmd_async_git
_git_prompt_ready "$_git_prompt_fd"
expect "$_git_prompt_info" '(test%%F)'
cd "$work"
_precmd_async_git
_git_prompt_ready "$_git_prompt_fd"
expect "$_git_prompt_info" ''
