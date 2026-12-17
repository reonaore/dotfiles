setopt PROMPT_SUBST
autoload -Uz add-zsh-hook
_git_prompt_info=""

_git_prompt_status() {
  emulate -L zsh
  local report line branch oid xy staged dirty stash untracked ahead behind upstream
  report=$(git --no-optional-locks status --porcelain=v2 --branch --show-stash 2>/dev/null) || { print; return; }
  for line in "${(@f)report}"; do
    case "$line" in
      '# branch.head '*) branch=${line#\# branch.head } ;;
      '# branch.oid '*) oid=${line#\# branch.oid } ;;
      '# branch.ab '*)
        ahead=${${line##*+}%% *}
        behind=${line##*-}
        (( ahead )) && upstream+="↑$ahead"
        (( behind )) && upstream+="↓$behind"
        [[ -n $upstream ]] || upstream='='
        ;;
      '# stash '*) stash='$' ;;
      '1 '*|'2 '*|'u '*)
        xy=${line[3,4]}
        [[ $xy[1] != . ]] && staged='+'
        [[ $xy[2] != . ]] && dirty='*'
        ;;
      '? '*) untracked='%' ;;
    esac
  done
  [[ $branch == '(detached)' ]] && branch=${oid[1,7]}
  local flags="$dirty$staged$stash$untracked$upstream"
  print -r -- "($branch${flags:+ $flags})"
}

_git_prompt_ready() {
  local result
  IFS= read -r -u "$1" result
  zle -F "$1"
  exec {_git_prompt_fd}<&-
  unset _git_prompt_fd
  # Escape prompt expansions in branch names and the untracked marker.
  _git_prompt_info=${result//\%/%%}
  if [[ -n $result ]] && zle; then zle reset-prompt; fi
}

_precmd_async_git() {
  if [[ -n ${_git_prompt_fd-} ]]; then
    zle -F "$_git_prompt_fd"
    exec {_git_prompt_fd}<&-
  fi
  _git_prompt_info=""
  exec {_git_prompt_fd}< <(_git_prompt_status)
  zle -F "$_git_prompt_fd" _git_prompt_ready
}
add-zsh-hook precmd _precmd_async_git
