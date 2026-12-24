alias g='git'
alias ga='git add'
alias gaa='git add --all'
alias gau='git add --update'
alias gb='git branch'
alias gc='git commit -v'
alias gc!='git commit --verbose --amend'
alias gcn!='git commit --verbose --no-edit --amend'
alias gcm='git commit -m'
alias gco='git checkout'
alias gcp='git cherry-pick'
alias gclean='git clean --interactive -d'
alias gd='git diff'
alias gfa='git fetch --all --tags --prune --jobs=10'
alias gl='git pull'
alias gm='git merge'
alias gp='git push'
alias gpf='git push --force-with-lease --force-if-includes'
alias grhh='git reset --hard'
alias gss='git status --short'
alias gst='git status'
alias gstc='git stash clear'
alias gstl='git stash list'
alias gstp='git stash pop'
alias gstu='git stash push --include-untracked'
alias gswc='git switch --create'
alias glo='git log --oneline --decorate'
alias glog='git log --oneline --decorate --graph'

gpsup() {
  local branch
  branch=$(git symbolic-ref --short HEAD) || return
  git push --set-upstream origin "$branch" "$@"
}

_git_main_branch() {
  local remote ref
  for remote in origin upstream; do
    if ref=$(git symbolic-ref -q "refs/remotes/$remote/HEAD" 2>/dev/null); then
      print -r -- "${ref#refs/remotes/$remote/}"
      return
    fi
  done
  for ref in refs/{heads,remotes/{origin,upstream}}/{main,trunk,mainline,default,stable,master}; do
    if git show-ref --verify --quiet "$ref"; then
      print -r -- "${ref:t}"
      return
    fi
  done
  print -u2 'Cannot determine the default branch'
  return 1
}

gswm() {
  local branch
  branch=$(_git_main_branch) || return
  git switch "$branch" "$@"
}

gbda() {
  local branch primary
  primary=$(_git_main_branch) || return
  local format='%(if)%(worktreepath)%(then)%(else)%(refname:lstrip=2)%(end)'
  git for-each-ref --merged=HEAD --format="$format" refs/heads | while IFS= read -r branch; do
    case "$branch" in
      ''|"$primary"|main|master|trunk|mainline|default|stable|dev|devel|develop|development) continue ;;
    esac
    git branch --delete -- "$branch"
  done
}

gsw() {
  local branch
  branch=$(git for-each-ref --format='%(refname:lstrip=2)' refs/heads |
    fzf --reverse --query="${1:-}" --select-1 --exit-0) || return
  [[ -n "$branch" ]] && git switch -- "$branch"
}

alias pr='gh pr view -w'
# Aliases are expanded before the first preexec hook activates mise.
alias prr='gh pr ready'

ghub() {
  local repo
  repo=$(ghq list | fzf --reverse --query="${1:-}" --select-1 --exit-0) || return
  hub browse "$(echo "$repo" | cut -d '/' -f2,3)"
}

gi() {
  local repo
  repo=$(ghq list | fzf --reverse --query="${1:-}" --select-1 --exit-0) || return
  cd "$(ghq root)/$repo"
}
