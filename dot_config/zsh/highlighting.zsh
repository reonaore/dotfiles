autoload -Uz add-zle-hook-widget

_input_highlight_clear() {
  region_highlight=( "${(@)region_highlight:#*memo=input-highlight}" )
}

_input_highlight() {
  _input_highlight_clear
  setopt localoptions extendedglob
  [[ $CONTEXT == start && -n $BUFFER && $BUFFER != *$'\n'* ]] || return 0

  local token word style
  local -i start end=0 command_position=1
  # Tokenize and remove quotes without evaluating substitutions in the buffer.
  for token in "${(@z)BUFFER}"; do
    [[ -n $token ]] || continue
    while [[ ${BUFFER:$end:1} == [[:space:]] ]]; do
      (( ++end ))
    done
    start=end
    (( end += ${#token} ))
    case $token in
      '|'|'|&'|'&&'|'||'|';'|'&') command_position=1; continue ;;
      [[:alpha:]_][[:alnum:]_]#=*) (( command_position )) && continue ;;
    esac

    word=${(Q)token}
    [[ $token == '~/'* ]] && word=$HOME/${word:2}
    if (( command_position )); then
      command_position=0
      if builtin whence -w -- "$word" >/dev/null; then
        style=fg=green
      else
        style=fg=red
      fi
    elif [[ -e $word ]]; then
      style=fg=cyan,underline
    elif [[ $token == -* ]]; then
      style=fg=yellow
    else
      continue
    fi
    region_highlight+=( "$start $end $style memo=input-highlight" )
  done
}

add-zle-hook-widget line-pre-redraw _input_highlight
add-zle-hook-widget line-finish _input_highlight_clear
