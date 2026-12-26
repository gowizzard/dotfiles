if [[ -r "$HOME/.config/op/plugins.sh" ]]; then
    source "$HOME/.config/op/plugins.sh"
fi

export SSH_AUTH_SOCK="$HOME/.1password/agent.sock"
export DOTFILES_DIRECTORY="${DOTFILES_DIRECTORY:-$HOME/Documents/Projects/dotfiles}"

# Keep the first occurrence of each directory when reloading .zshrc.
typeset -U path PATH
path=(
    "$HOME/.local/bin"
    "$HOME/.cargo/bin"
    /opt/homebrew/opt/make/libexec/gnubin
    /opt/homebrew/sbin
    /opt/homebrew/bin
    "$path[@]"
)
if (( $+commands[python3] )); then
    path+=("$(python3 -S -c 'import site; print(site.getuserbase())')/bin")
fi
path+=("/Applications/Visual Studio Code.app/Contents/Resources/app/bin")

alias szsh='source "$HOME/.zshrc"'
alias vim="nvim"
alias make="gmake"
alias cat="bat"
alias neofetch="fastfetch"
alias bbrew='brew bundle dump --file="$DOTFILES_DIRECTORY/Brewfile" --force'
