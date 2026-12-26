set -gx fish_greeting
set -gx PROJECTS_DIRECTORY $HOME/Documents/Projects
set -gx DOTFILES_DIRECTORY $PROJECTS_DIRECTORY/dotfiles
set -gx SSH_AUTH_SOCK $HOME/.1password/agent.sock
set -gx COMPOSE_BAKE true
set -gx HOMEBREW_BUNDLE_NO_DESCRIBE 1

# Keep the same search order when starting a nested shell.
fish_add_path --path --move $HOME/.cargo/bin /opt/homebrew/opt/make/libexec/gnubin \
    /opt/homebrew/sbin /opt/homebrew/bin $HOME/.local/bin

if set -l python (command -s python3)
    # Homebrew's framework path gives us the version without starting Python.
    if test -n "$PYTHONUSERBASE"
        fish_add_path --path --move "$PYTHONUSERBASE/bin"
    else if set -l version_number (path resolve $python | string match -rg '/Python\.framework/Versions/([0-9]+\.[0-9]+)/')
        fish_add_path --path --move "$HOME/Library/Python/$version_number/bin"
    else
        set -l user_base ($python -m site --user-base)
        and fish_add_path --path --move $user_base/bin
    end
end

fish_add_path --path --move "/Applications/Visual Studio Code.app/Contents/Resources/app/bin" \
    "$HOME/Library/Application Support/JetBrains/Toolbox/scripts"
fish_add_path --path --append $HOME/.docker/bin
# fish_add_path also returns 1 when the directory is already on PATH.
return 0
