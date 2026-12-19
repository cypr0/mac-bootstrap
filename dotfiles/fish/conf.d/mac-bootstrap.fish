# mac-bootstrap fish configuration.
#
# Installed to ~/.config/fish/conf.d/ by ./bootstrap.sh dotfiles, which
# replaces it with the repository version (keeping a backup). fish reads
# conf.d before config.fish, so put personal settings in config.fish.

# Homebrew on Apple silicon or Intel.
for brew in /opt/homebrew/bin/brew /usr/local/bin/brew
    if test -x $brew
        $brew shellenv fish | source
        break
    end
end

set -gx EDITOR nano
set -gx HOMEBREW_NO_ANALYTICS 1

if not status is-interactive
    exit
end

# --- Tools -------------------------------------------------------------------

type -q starship; and starship init fish | source
type -q direnv; and direnv hook fish | source
type -q mise; and mise activate fish | source

# --- Behaviour -----------------------------------------------------------------

# List the directory after cd. Wraps fish's own cd, so "cd -", prevd and
# nextd keep working.
if functions -q cd; and not functions -q __mac_bootstrap_cd
    functions --copy cd __mac_bootstrap_cd
    function cd --wraps cd --description 'Change directory, then list it'
        __mac_bootstrap_cd $argv; and ls
    end
end

function rm --wraps rm --description 'rm that asks before each removal'
    command rm -i $argv
end

alias grep 'grep --color=auto'

# --- General -------------------------------------------------------------------

function ffs --description 'Run the previous command again with sudo'
    eval sudo $history[1]
end

alias reload 'exec fish'
alias c 'clear; and pwd'
alias cls clear
alias dfh 'df -h'
alias duh 'du -h -d 1'
alias ports 'sudo lsof -i -P | grep LISTEN'
alias topcpu 'ps -Arco pid,comm,%cpu,%mem | head -n 11'
alias flushdns 'sudo dscacheutil -flushcache; and sudo killall -HUP mDNSResponder; and echo "DNS cache flushed"'

# --- Homebrew ------------------------------------------------------------------

alias bi 'brew install'
alias br 'brew uninstall'
alias bupd 'brew update'
alias bupg 'brew upgrade'
alias buu 'brew update; and brew upgrade'
alias bcleanup 'brew cleanup; and brew autoremove'

# --- Git -----------------------------------------------------------------------

alias g git
alias gfu 'git fetch upstream'
alias gfo 'git fetch origin'
alias gs 'git status'
alias gd 'git diff'
alias gl 'git log --oneline --graph --decorate --color'
alias ga 'git add'
alias gaa 'git add -A'
alias gcom 'git commit'
alias gcomm 'git commit -m'
alias gcoma 'git add -A; and git commit'
alias gcommend 'git add -A; and git commit --amend --no-edit'
alias gpull 'git pull --rebase'
alias gpush 'git push origin HEAD'
alias gnb 'git checkout -b'
alias gbr 'git branch'
alias gsw 'git switch'
alias gcp 'git cherry-pick'
alias gcl 'git clone'
alias gtag 'git tag'
alias gr 'git rebase'
alias gm 'git merge'
alias gstash 'git stash'
alias gsl 'git stash list'
alias gsp 'git stash pop'
alias grmbranch 'git branch -d'
alias gremotes 'git remote -v'
alias gsubupd 'git submodule update --remote --merge'

# --- Kubernetes and Flux -------------------------------------------------------

alias kgp 'kubectl get pods -A'
alias kgn 'kubectl get nodes -o wide'
alias kctx 'kubectl config get-contexts'
alias kns 'kubectl config get-contexts -o name'
alias fgk 'flux get kustomizations'
alias fgs 'flux get sources git'

# --- Development ---------------------------------------------------------------

# Serves the current folder on this Mac only, not on the network.
alias pyserve 'python3 -m http.server --bind 127.0.0.1 8000'
alias venv 'python3 -m venv .venv; and source .venv/bin/activate.fish'
alias codeo 'code .'
