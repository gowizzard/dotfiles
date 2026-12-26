# Disable the default welcome message.
set -gx fish_greeting

# Paths to specific directories.
set -gx PROJECTS_DIRECTORY $HOME/Documents/Projects
set -gx DOTFILES_DIRECTORY $PROJECTS_DIRECTORY/dotfiles

# Path for the 1Password SSH auth socket.
set -gx SSH_AUTH_SOCK $HOME/.1password/agent.sock

# Delegate Docker Compose builds to Bake for better performance.
set -gx COMPOSE_BAKE true

# Skip description comments when running brew bundle dump.
set -gx HOMEBREW_BUNDLE_NO_DESCRIBE 1

# Paths for Cargo, Homebrew packages and locally installed binaries.
# Keep the same search order when starting a nested shell.
fish_add_path --path --move $HOME/.cargo/bin /opt/homebrew/opt/make/libexec/gnubin \
    /opt/homebrew/sbin /opt/homebrew/bin $HOME/.local/bin

# Path for Python scripts installed with pip install --user.
# Homebrew's framework path gives us the version without starting Python.
if set -l python (command -s python3)
    if test -n "$PYTHONUSERBASE"
        fish_add_path --path --move "$PYTHONUSERBASE/bin"
    else if set -l version_number (path resolve $python | string match -rg '/Python\.framework/Versions/([0-9]+\.[0-9]+)/')
        fish_add_path --path --move "$HOME/Library/Python/$version_number/bin"
    else
        set -l user_base ($python -m site --user-base)
        and fish_add_path --path --move $user_base/bin
    end
end

# Command-line launchers for Visual Studio Code and JetBrains Toolbox applications.
fish_add_path --path --move "/Applications/Visual Studio Code.app/Contents/Resources/app/bin" \
    "$HOME/Library/Application Support/JetBrains/Toolbox/scripts"

# Append Docker Desktop's commands so existing tools on PATH take precedence.
fish_add_path --path --append $HOME/.docker/bin

# fish_add_path also returns 1 when the directory is already on PATH.
return 0
