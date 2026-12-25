autoload -U compinit && compinit -i

[[ -r "$XDG_CONFIG_HOME/zsh/nix.zsh" ]] && source "$XDG_CONFIG_HOME/zsh/nix.zsh"

alias v=nvim
alias zed=zeditor
alias k=kubectl
