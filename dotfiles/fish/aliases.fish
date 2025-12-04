# ==============================
# mac-bootstrap Fish Aliases & Functions
# ==============================

# ------------------------------
# General Utilities
# ------------------------------

# Repeat the last command with sudo
function ffs
    eval sudo $history[1]
end

# Quick reload of Fish configuration
alias reload='source ~/.config/fish/config.fish && echo "🔄 Fish config reloaded."'

# Clear screen and print working dir
alias c='clear && pwd'

# ------------------------------
# Homebrew Shortcuts
# ------------------------------
alias bi='brew install'
alias br='brew uninstall'
alias bupd='brew update'
alias bupg='brew upgrade'
alias buu='brew update && brew upgrade'
alias bcleanup='brew cleanup && brew autoremove'

# ------------------------------
# Git Shortcuts
# ------------------------------
alias g='git'
alias gfu='git fetch upstream'
alias gfo='git fetch origin'
alias gs='git status'
alias gd='git diff'
alias gl='git log --oneline --graph --decorate --color'
alias ga='git add'
alias gaa='git add -A'
alias gcom='git commit'
alias gcomm='git commit -m'
alias gcoma='git add -A && git commit'
alias gcommend='git add -A && git commit --amend --no-edit'
alias gpull='git pull --rebase'
alias gpush='git push origin HEAD'
alias gnb='git checkout -b'
alias gbr='git branch'
alias gsw='git switch'
alias gcp='git cherry-pick'
alias gcl='git clone'
alias gtag='git tag'
alias gr='git rebase'
alias gm='git merge'
alias gstash='git stash'
alias gsl='git stash list'
alias gsp='git stash pop'
alias grmbranch='git branch -d'
alias gremotes='git remote -v'
alias gsubupd='git submodule update --remote --merge'

# ------------------------------
# Kubernetes & Flux
# ------------------------------
alias kgp='kubectl get pods -A'
alias kgn='kubectl get nodes -o wide'
alias kctx='kubectl config get-contexts'
alias kns='kubectl config get-contexts --no-headers | awk "{print \$2}"'

alias fgk='flux get kustomizations'
alias fgs='flux get sources git'

# ------------------------------
# System Shortcuts
# ------------------------------
alias flushdns='sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder; echo "🔄 DNS cache flushed."'
alias cls='clear'
alias dfh='df -h'
alias duh='du -h -d 1'
alias ports='sudo lsof -i -P | grep LISTEN'
alias topcpu='ps -Ao pid,comm,%cpu,%mem --sort=-%cpu | head -n 10'

# ------------------------------
# Development Helpers
# ------------------------------
alias pyserve='python3 -m http.server 8000'
alias venv='python3 -m venv .venv && source .venv/bin/activate.fish'
alias codeo='code .'

# (Brew and Git completions are auto-loaded via Homebrew in Fish)
# Nothing else needed 🎉