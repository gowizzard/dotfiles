if test -r "$HOME/.config/op/plugins.sh"
    source "$HOME/.config/op/plugins.sh"
end

status is-interactive; or return 0

abbr -a vim nvim
abbr -a make gmake
abbr -a cat bat
abbr -a neofetch fastfetch

abbr -a dotfiles cd $DOTFILES_DIRECTORY
abbr -a sfish source $HOME/.config/fish/config.fish
abbr -a bbrew brew bundle dump --file=$DOTFILES_DIRECTORY/Brewfile --force
abbr -a dprune docker system prune -a -f

if command -q starship
    starship init fish --print-full-init | source
end

if command -q zoxide
    zoxide init fish | source
    abbr -a cd z
end
