### Added by Zinit's installer
if [[ ! -f $HOME/.local/share/zinit/zinit.git/zinit.zsh ]]; then
    print -P "%F{33} %F{220}Installing %F{33}ZDHARMA-CONTINUUM%F{220} Initiative Plugin Manager (%F{33}zdharma-continuum/zinit%F{220})…%f"
    command mkdir -p "$HOME/.local/share/zinit" && command chmod g-rwX "$HOME/.local/share/zinit"
    command git clone https://github.com/zdharma-continuum/zinit "$HOME/.local/share/zinit/zinit.git" && \
        print -P "%F{33} %F{34}Installation successful.%f%b" || \
        print -P "%F{160} The clone has failed.%f%b"
fi

source "$HOME/.local/share/zinit/zinit.git/zinit.zsh"
autoload -Uz _zinit
(( ${+_comps} )) && _comps[zinit]=_zinit
### End of Zinit's installer chunk

# Environment
export DOCKER_HOST=unix://$XDG_RUNTIME_DIR/podman/podman.sock
export DOCKER_SOCK=$XDG_RUNTIME_DIR/podman/podman.sock
export EDITOR=nvim

# Binary paths (set early so tool integrations can find binaries)
typeset -U path
path+=$HOME/.local/bin
path+=$HOME/.bun/bin
path+=$HOME/.cargo/bin
path+=$HOME/.krew/bin
export PATH

# The next line updates PATH for the Google Cloud SDK.
if [ -f "$HOME/google-cloud-sdk/path.zsh.inc" ]; then . "$HOME/google-cloud-sdk/path.zsh.inc"; fi

# Zsh Plugins
zinit light zsh-users/zsh-autosuggestions
zinit wait lucid for \
    zsh-users/zsh-syntax-highlighting

# Load completions - zsh-completions must load before compinit
zinit ice blockf
zinit light zsh-users/zsh-completions

# Hand-installed completions that no package ships (e.g. _flux)
fpath=($HOME/.local/share/zsh/completions $fpath)

# Rebuild the completion dump once it is over 24 hours old; otherwise trust it unchecked
autoload -Uz compinit bashcompinit
() {
    (( $# )) && rm -f -- "$1"
    if [[ -f ${ZDOTDIR:-$HOME}/.zcompdump ]]; then
        compinit -C
    else
        compinit
    fi
} ${ZDOTDIR:-$HOME}/.zcompdump(N.mh+24)
bashcompinit

# gcloud completions (requires bashcompinit, can't be pre-generated)
if [ -f "$HOME/google-cloud-sdk/completion.zsh.inc" ]; then . "$HOME/google-cloud-sdk/completion.zsh.inc"; fi

# fzf-tab must load after compinit
zinit light Aloxaf/fzf-tab

# kubectl plugin completions - intercept "kubectl <plugin>" and delegate
# to the plugin's own completion (e.g. kubectl-cnpg __complete ...)
_kubectl_plugin_completer() {
    local -a plugins=(cnpg)
    if (( CURRENT >= 3 )) && (( ${plugins[(Ie)${words[2]}]} )); then
        local plugin=${words[2]}
        words=(kubectl-${plugin} "${words[@]:2}")
        (( CURRENT-- ))
        _kubectl-${plugin}
    else
        _kubectl "$@"
    fi
}
compdef _kubectl_plugin_completer kubectl k

# History
HISTSIZE=10000
HISTFILE=$HOME/.zsh_history
SAVEHIST=$HISTSIZE
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_find_no_dups

setopt AUTO_CD              # Type a directory name to 'cd' into it without typing 'cd'
setopt GLOB_DOTS            # Include hidden files in completions/wildcards
setopt INTERACTIVE_COMMENTS # Allow pasting commands with comments directly into the shell

# Cached eval helper - regenerates when the binary changes
_cached_eval() {
    local name=$1; shift
    local cache_file="$HOME/.cache/zsh/${name}.zsh"
    local bin_path="${commands[$1]}"
    if [[ ! -f "$cache_file" ]] || [[ -n "$bin_path" && "$bin_path" -nt "$cache_file" ]]; then
        mkdir -p "$HOME/.cache/zsh"
        "$@" > "$cache_file"
    fi
    source "$cache_file"
}

# LS_COLORS must be set before the list-colors zstyle reads it; the fixed TERM stops a
# terminal-less shell from caching an empty value (env and dircolors share coreutils' updates)
_cached_eval dircolors env TERM=xterm-256color dircolors -b

# Completion styling
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'

# Starship Prompt
_cached_eval starship starship init zsh

# Integrations
if [[ "$CLAUDECODE" != "1" ]]; then
    _cached_eval fzf fzf --zsh
    _cached_eval zoxide zoxide init --cmd cd zsh
fi
_cached_eval direnv direnv hook zsh
_cached_eval cnpg kubectl-cnpg completion zsh

autoload -Uz up-line-or-beginning-search
autoload -Uz down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey "^[[A" up-line-or-beginning-search
bindkey "^[[B" down-line-or-beginning-search

bindkey "^[[H" beginning-of-line
bindkey "^[[F" end-of-line
bindkey "^[[3~" delete-char

# Aliases
if [[ "$CLAUDECODE" != "1" ]]; then
    alias k="kubectl"
    alias j="just"
    alias ls="eza -lah --icons --git --group-directories-first --group"
    alias tree="eza --tree --icons"
    alias df=duf
fi

[[ -f ~/.config/op/plugins.sh ]] && source ~/.config/op/plugins.sh


# bun completions
[ -s "/home/antony/.bun/_bun" ] && source "/home/antony/.bun/_bun"

[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
