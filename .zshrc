# Tools installed by install-deps.sh (claude, lazygit, ...) live here. Appended, not prepended, so a
# file dropped in this user-writable dir cannot shadow system binaries (sudo, ssh, ...).
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$PATH:$HOME/.local/bin" ;; esac
# opencode's official installer drops its binary here. Appended for the same reason as above.
case ":$PATH:" in *":$HOME/.opencode/bin:"*) ;; *) export PATH="$PATH:$HOME/.opencode/bin" ;; esac

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
#ZSH_THEME="robbyrussell"
ZSH_THEME="dst"


# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git zsh-autosuggestions zsh-syntax-highlighting)   # syntax-highlighting must stay last

source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='nvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

alias v="nvim"
alias vim="nvim"
alias l="eza"
alias ll="eza -lha"
. "$HOME/.cargo/env"
command -v fzf >/dev/null && source <(fzf --zsh)
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"   # z / zi

# nvm (same path on macOS and Linux)
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"
# nvm.sh prepends the active node; move it behind the system dirs (no shadowing of sudo, ssh, ...).
[[ -n $NVM_BIN ]] && path=(${path:#$NVM_BIN} $NVM_BIN)

[ -f ~/.secrets ] && source ~/.secrets  # other secrets (untracked)
# No GitHub token is exported here: `gh` keeps it in the keyring (`gh auth login`).

# System update (picks the right script for this OS)
alias upd="~/dotfiles/update.sh"
alias update="~/dotfiles/update.sh"

# Keep secrets out of shell history (leading space = not recorded)
setopt HIST_IGNORE_SPACE
HISTORY_IGNORE="*(KEY|TOKEN|SECRET|PASSWORD)*=*"

# ---- Aliases ----
# Navegação / arquivos
alias ..="cd .."
alias ...="cd ../.."
alias lt="eza --tree --level=2"
alias ff='fd | fzf'
alias dotfiles="cd ~/dotfiles"
alias zshrc="nvim ~/dotfiles/.zshrc"
alias reload="source ~/.zshrc"

# Git (o plugin git do oh-my-zsh já traz gl=pull, gf=fetch, gfa=fetch --all --prune,
# gup=pull --rebase, gp=push, gpf=push --force-with-lease, gst, gsw, gsta, ...)
alias lg="lazygit"
alias gsync="git fetch --all --prune && git pull --rebase --autostash"
alias gfp="git fetch && git pull --rebase"
alias gcr="git clean -fxd && git reset --hard"
alias gclean="git branch --merged | grep -vE '^\*|main|master|develop' | xargs -r git branch -d"
alias ghpr="gh pr create --fill"
alias ghprs="gh pr list"
alias ghv="gh repo view --web"

# tmux
alias ta="tmux attach -t"
alias tn="tmux new -s"
alias tl="tmux ls"

# Rust
alias cb="cargo build"
alias cr="cargo run"
alias ct="cargo nextest run"
alias cc="cargo clippy --all-targets -- -D warnings"
alias cw="cargo watch -x check"

# Node: detecta o gerenciador pelo lockfile (pnpm > yarn > npm)
_pm() {
  local d=$PWD
  while [[ $d != / ]]; do
    [[ -f $d/pnpm-lock.yaml ]] && { echo pnpm; return; }
    [[ -f $d/yarn.lock ]] && { echo yarn; return; }
    [[ -f $d/package-lock.json ]] && { echo npm; return; }
    d=${d:h}
  done
  echo npm
}
ni() { $(_pm) install "$@"; }                    # install
na() { $(_pm) add "$@"; }                      # add dep (npm add = install)
nr() { $(_pm) run "$@"; }                        # run script
nd() { $(_pm) run dev "$@"; }
nb() { $(_pm) run build "$@"; }
nt() { $(_pm) run test "$@"; }
nl() { $(_pm) run lint "$@"; }
alias pn="pnpm"
alias y="yarn"

# Sistema
alias ports="lsof -iTCP -sTCP:LISTEN -n -P"
alias myip="curl -s ifconfig.me"
alias path='echo $PATH | tr ":" "\n"'
