autoload -Uz add-zle-hook-widget

_history_suggestion_clear() {
  POSTDISPLAY=''
  region_highlight=( "${(@)region_highlight:#*memo=history-suggestion}" )
}

_history_suggestion_show() {
  _history_suggestion_clear
  [[ $KEYMAP == (main|viins) && -n $BUFFER && -z $RBUFFER ]] || return 0
  [[ $BUFFER != *$'\n'* && $CONTEXT == start ]] || return 0

  # History is searched newest first. Quote pattern characters in the input.
  local match_line=${history[(r)${(b)BUFFER}*]}
  [[ $match_line != *$'\n'* && ${#match_line} -gt ${#BUFFER} ]] || return 0
  POSTDISPLAY=${match_line:${#BUFFER}}
  region_highlight+=( "${#BUFFER} ${#match_line} fg=8 memo=history-suggestion" )
}

_history_suggestion_accept() {
  if [[ -n $POSTDISPLAY && -z $RBUFFER ]]; then
    LBUFFER+=$POSTDISPLAY
    _history_suggestion_clear
  elif [[ $KEYS == $'\x05' ]]; then  # Ctrl+E without a suggestion
    zle .end-of-line
  else
    zle .vi-forward-char
  fi
}

add-zle-hook-widget line-pre-redraw _history_suggestion_show
add-zle-hook-widget line-finish _history_suggestion_clear
zle -N _history_suggestion_accept
bindkey -M viins '^E' _history_suggestion_accept  # Ctrl+E
bindkey -M viins '^[[C' _history_suggestion_accept  # Right Arrow (→)
bindkey -M viins '^[OC' _history_suggestion_accept  # Right Arrow (→) in application cursor mode
