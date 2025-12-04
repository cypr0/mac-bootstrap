# ==============================
# Fish Config - Main
# ==============================

# Load user aliases and functions
if test -f ~/.config/fish/aliases.fish
    source ~/.config/fish/aliases.fish
end

# Initialize Starship prompt
if type -q starship
    starship init fish | source
end

# Set Fish history size and behavior
set -U fish_history 5000
set -U fish_autosuggestion_delay 200

# Colorize grep output by default
alias grep='grep --color=auto'

# Improve safety for cd and rm
function cd --description 'Navigate directory, list contents'
    set -l dir $argv[1]  # erstes Argument
    builtin cd $dir; and ls
end

function rm
    command rm -i $argv
end

# Set default editor
set -Ux EDITOR nano

# Homebrew-Umgebung für fish
if type -q brew
    eval (/opt/homebrew/bin/brew shellenv)
end