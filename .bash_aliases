# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'

    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

# some more ls aliases
alias ll='ls -alhF'
alias la='ls -A'
alias l='ls -CF'

alias less='less -R -i'

alias ai='sudo aptitude install'
alias as='sudo aptitude search'
function asi() { ai $(as "$@" | fzf | awk '{print $2}') ; }

# git aliases
function gitcc() { git clone "$@" && cd `ls -t | head -1`; }
alias git..='cd $(git rev-parse --show-toplevel || echo ".")'

# force colors in tmux
alias tmux='tmux -2'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

function psgrep() { ps auxf | grep -v grep | grep "$@" -i --color=auto; }

function netgrep() { netstat -tulpn | ag "$@"; }

function nfind() { find . -iname "*$@*"; }

function search_history() { eval $(history | awk -F"  " '{print $2}' | sort -u | fzf); }

bind '"\e\C-r":"\C-a search_history -- \C-j"'

alias trm='trash-put'

alias be="bundle exec"

function meteo() { curl -4 "http://wttr.in/$(echo ${@:-zurich} | tr ' ' _)"; }

# `fuck` for `thefuck`
alias fuck='TF_CMD=$(TF_ALIAS=fuck PYTHONIOENCODING=utf-8 TF_SHELL_ALIASES=$(alias) thefuck $(fc -ln -1)) && eval $TF_CMD && history -s $TF_CMD'

alias ag='ag --path-to-ignore ~/.ignore --hidden'

alias e=$EDITOR

sbxrun() (
  name="$1"
  [ $# -gt 0 ] && shift

  # No name given: pick one with fzf, or type a new name to create it
  if [ -z "$name" ]; then
    if ! command -v fzf >/dev/null; then
      echo "usage: sbxrun <sandbox-name> [args...]  (install fzf to pick from a list)" >&2
      exit 1
    fi
    out=$(sbx ls | fzf --header-lines=1 --print-query --prompt='sandbox> ' --height=40% --reverse)
    rc=$?
    [ $rc -eq 130 ] && exit 130            # Esc / Ctrl-C: abort
    picked=$(sed -n 2p <<<"$out" | awk '{print $1}')
    name=${picked:-$(head -n1 <<<"$out")}  # no match: use the typed text as a new name
    if [ -z "$name" ]; then
      echo "sbxrun: no sandbox selected" >&2
      exit 1
    fi
  fi

  cleanup() {
    [ -n "$TMUX" ] || return
    tmux set -pu @tmux_title \; select-pane -T "$(hostname)"
    if ! tmux list-panes -F '#{@tmux_title}' | grep -q .; then
      tmux set -wu pane-border-status
    fi
  }
  trap cleanup EXIT
  trap 'exit 130' INT TERM HUP

  if [ -n "$TMUX" ]; then
    tmux set -p @tmux_title "$name" \; set -w pane-border-status top
  fi

  # Existing sandbox: attach to it
  if sbx ls 2>/dev/null | awk 'NR>1 {print $1}' | grep -qxF -- "$name"; then
    sbx run --name "$name" "$@"
    exit
  fi

  # New sandbox: work out the agent from the name
  case "${name,,}" in
    *claude*) agent=claude ;;
    *codex*)  agent=codex ;;
    *)
      echo "sbxrun: can't tell the agent from '$name' (expected 'claude' or 'codex' in the name)" >&2
      exit 1
      ;;
  esac

  # Clone mode if the name contains -clone
  clone=()
  [[ "$name" == *-clone* ]] && clone=(--clone)

  sbx env run --env-arg "agent=$agent" --name "$name" "${clone[@]}" "$@"
)
