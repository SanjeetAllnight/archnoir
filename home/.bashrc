#
# ~/.bashrc
#

# Exit if not interactive
[[ $- != *i* ]] && return

# ----------------------------
# Bash Completion
# ----------------------------
if [ -f /usr/share/bash-completion/bash_completion ]; then
    source /usr/share/bash-completion/bash_completion
fi

# ----------------------------
# ble.sh (Fish-style suggestions)
# ----------------------------

# ----------------------------
# Starship Prompt
# ----------------------------
eval "$(starship init bash)"

# ----------------------------
# Better History
# ----------------------------
HISTSIZE=10000
HISTFILESIZE=20000

shopt -s histappend
PROMPT_COMMAND='history -a'

# ----------------------------
# Useful Aliases
# ----------------------------
alias ls='ls --color=auto'
alias ll='ls -lah'
alias la='ls -A'
alias grep='grep --color=auto'

alias cls='clear'

alias ..='cd ..'
alias ...='cd ../..'

alias update='sudo pacman -Syu'

alias c='clear'

# ----------------------------
# Editor
# ----------------------------
export EDITOR=nvim
# ----------------------------

# ----------------------------
# Starship
# ----------------------------
eval "$(starship init bash)"

# Run Fastfetch only in interactive terminals
if [[ $- == *i* ]] && command -v fastfetch >/dev/null; then
     fastfetch --disable-linewrap true
fi

# Added by flyctl installer
export FLYCTL_INSTALL="/home/sanjeet/.fly"
export PATH="$FLYCTL_INSTALL/bin:$PATH"


# Added by Antigravity CLI installer
export PATH="/home/sanjeet/.local/bin:$PATH"

# opencode
export PATH=/home/sanjeet/.opencode/bin:$PATH
