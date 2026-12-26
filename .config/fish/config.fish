# Fish loads this file for every shell, after the environment in conf.d/env.fish.
# Load the 1Password shell plugins when available.
if test -r "$HOME/.config/op/plugins.sh"
    source "$HOME/.config/op/plugins.sh"
end

# Skip abbreviations and prompt setup for scripts and fish -c.
status is-interactive; or return 0

# Add abbreviations here. Abbreviations are shortcuts for commands. For example,
# `abbr -a vim nvim` will allow you to use `vim` as a shortcut for `nvim`.
abbr -a vim nvim
abbr -a make gmake
abbr -a cat bat
abbr -a neofetch fastfetch

abbr -a dotfiles cd $DOTFILES_DIRECTORY
abbr -a sfish source $HOME/.config/fish/config.fish
abbr -a bbrew brew bundle dump --file=$DOTFILES_DIRECTORY/Brewfile --force
abbr -a dprune docker system prune -a -f

# Add initialization scripts for interactive shells here.
if command -q starship
    starship init fish --print-full-init | source
end

if command -q zoxide
    zoxide init fish | source
    abbr -a cd z
end
