# Define plugins for 1Password.
if [[ -r "$HOME/.config/op/plugins.sh" ]]; then
    source "$HOME/.config/op/plugins.sh"
fi

# Path for the 1Password SSH auth socket.
export SSH_AUTH_SOCK="$HOME/.1password/agent.sock"

# Default location of my dotfiles when starting Zsh directly.
export DOTFILES_DIRECTORY="${DOTFILES_DIRECTORY:-$HOME/Documents/Projects/dotfiles}"

# Paths for locally installed binaries, Cargo and Homebrew packages.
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

# Path for Python scripts installed with pip install --user.
if (( $+commands[python3] )); then
    path+=("$(python3 -S -c 'import site; print(site.getuserbase())')/bin")
fi

# Path for Visual Studio Code.
path+=("/Applications/Visual Studio Code.app/Contents/Resources/app/bin")

# Aliases to reload this file and use modern alternatives to common CLI tools.
alias szsh='source "$HOME/.zshrc"'
alias vim="nvim"
alias make="gmake"
alias cat="bat"
alias neofetch="fastfetch"

# Alias to back up my Homebrew packages in the dotfiles repository.
alias bbrew='brew bundle dump --file="$DOTFILES_DIRECTORY/Brewfile" --force'
