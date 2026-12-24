# Run via zsh -ic so the applied interactive configuration is loaded.
setopt err_exit pipe_fail

expect() {
  if [[ $1 != "$2" ]]; then
    print -u2 -r -- "Expected '$2', got '$1'"
    exit 1
  fi
}

expect "${+functions[zinit]}" 0
expect "${+functions[_zsh_autosuggest_start]}" 0
expect "${_comps[git]}" _git
# Exercise the regular terminal startup branch in a fresh shell without -c state.
zsh -fic '
  unset ZSH_EXECUTION_STRING
  ZDOTDIR=$1
  source "$ZDOTDIR/.zshrc"
  (( ! ${+_comps} && ! ${+functions[mise]} )) || exit 1
  [[ $widgets[expand-or-complete] == user:_lazy_completion ]] || exit 1
  (( ${preexec_functions[(I)_mise_lazy_init]} )) || exit 1
  _mise_lazy_init
  (( ${+functions[mise]} && ! ${preexec_functions[(I)_mise_lazy_init]:-0} ))
' zsh "$ZDOTDIR"
expect "$(KEYMAP=main _vi_cursor)" $'\e[6 q'
expect "$(KEYMAP=viins _vi_cursor)" $'\e[6 q'
expect "$(KEYMAP=vicmd _vi_cursor)" $'\e[2 q'
expect "$(_vi_cursor_reset)" $'\e[0 q'
expect "$(bindkey -lL main)" 'bindkey -A viins main'
expect "$(bindkey -M viins '^[')" '"^[" vi-cmd-mode'
expect "$(bindkey -M viins '^A')" '"^A" beginning-of-line'
expect "$(bindkey -M viins '^B')" '"^B" backward-char'
expect "$(bindkey -M viins '^F')" '"^F" forward-char'
expect "$(bindkey -M viins '^K')" '"^K" kill-line'
expect "$(bindkey -M viins '^Y')" '"^Y" yank'
expect "$(bindkey -M viins '^P')" '"^P" up-history'
expect "$(bindkey -M viins '^N')" '"^N" down-history'
expect "$(bindkey -M viins '^R')" '"^R" fzf-history-selection'
expect "$(bindkey -M viins '^U')" '"^U" fzf-cdr'
expect "$(bindkey -M viins '^[[A')" '"^[[A" history-beginning-search-backward'
expect "$(bindkey -M viins '^[[B')" '"^[[B" history-beginning-search-forward'
expect "$(bindkey -M viins '^E')" '"^E" _history_suggestion_accept'
expect "$(bindkey -M viins '^[[C')" '"^[[C" _history_suggestion_accept'
expect "$(bindkey -M viins '^[OC')" '"^[OC" _history_suggestion_accept'

# Exercise the redraw and acceptance hooks with isolated history and ZLE state.
() {
  fc -p -a
  print -s 'echo older'
  print -s 'echo [*] newest'
  print -s 'unrelated'
  local CONTEXT=start KEYMAP=viins BUFFER=e LBUFFER RBUFFER POSTDISPLAY
  local -a region_highlight=('0 1 bold')
  _history_suggestion_show
  expect "$POSTDISPLAY" 'cho [*] newest'
  BUFFER='echo [*'
  _history_suggestion_show
  expect "$POSTDISPLAY" '] newest'
  LBUFFER=$BUFFER
  _history_suggestion_accept
  expect "$LBUFFER" 'echo [*] newest'
  expect "$POSTDISPLAY" ''
  expect "$region_highlight" '0 1 bold'
  KEYMAP=vicmd
  _history_suggestion_show
  expect "$POSTDISPLAY" ''
  KEYMAP=viins
  RBUFFER='[*'
  _history_suggestion_show
  expect "$POSTDISPLAY" ''
  RBUFFER=''
  BUFFER='absent'
  _history_suggestion_show
  expect "$POSTDISPLAY" ''
}

expect "$aliases[gst]" 'git status'
expect "$aliases[k]" kubectl
expect "$aliases[gpf]" 'git push --force-with-lease --force-if-includes'
expect "$aliases[gclean]" 'git clean --interactive -d'
expect "$aliases[grhh]" 'git reset --hard'
for helper in gpsup gswm gbda gsw ghub gi find_in_files; do
  expect "${+functions[$helper]}" 1
done

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd "$work"
() {
  local CONTEXT=start BUFFER='gst  "a file" --help | no-such-cmd'
  local -a region_highlight=('34 38 fg=8 memo=history-suggestion')
  touch 'a file'
  _input_highlight
  expect "$region_highlight[2]" '0 3 fg=green memo=input-highlight'
  expect "$region_highlight[3]" '5 13 fg=cyan,underline memo=input-highlight'
  expect "$region_highlight[4]" '14 20 fg=yellow memo=input-highlight'
  expect "$region_highlight[5]" '23 34 fg=red memo=input-highlight'
  BUFFER='echo missing $(touch unexpected)'
  _input_highlight
  expect "${#region_highlight}" 2
  expect "$region_highlight[2]" '0 4 fg=green memo=input-highlight'
  [[ ! -e unexpected ]]
  BUFFER='   '
  _input_highlight
  expect "$region_highlight" '34 38 fg=8 memo=history-suggestion'
}

git init -q -b main repo
cd repo
git config user.name Test
git config user.email test@example.invalid
print initial > tracked
git add tracked
git commit -qm initial
expect "$(_git_prompt_status)" '(main)'
gc! -qm amended
print updated >> tracked
gau
gcn! -q
expect "$(git log -1 --format=%s)" amended
expect "$(git show HEAD:tracked)" $'initial\nupdated'
expect "$(glo -1)" "$(git log --oneline --decorate -1)"
expect "$aliases[gcp]" 'git cherry-pick'
print staged >> tracked
git add tracked
print dirty >> tracked
touch other
expect "$(_git_prompt_status)" '(main *+%)'
gstu -q
expect "$(gss)" ''
gstp -q
expect "$(gss)" $' M tracked\n?? other'
gstu -q
expect "$(_git_prompt_status)" '(main $)'
gstc
gswc feature
git init -q --bare "$work/remote.git"
git remote add origin "$work/remote.git"
gpsup -q
expect "$(git rev-parse --abbrev-ref '@{u}')" origin/feature
git branch develop
git branch merged
gbda
expect "$(git branch --show-current)" feature
expect "$(git branch --list merged)" ''
git show-ref --verify --quiet refs/heads/develop
gswm
expect "$(git branch --show-current)" main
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
