# dotfiles

Here you can find my dotfiles and configurations that I use on my macOS system. I have been using these configurations for a while now, and I am quite happy with them. I have tried to keep the configurations as simple as possible, so that they can be easily understood and modified.

![macOS](https://github.com/user-attachments/assets/f7ce588e-80bd-48b8-af45-e4899843cf01)

This repository contains dotfiles and configuration settings for:

- Fish: My shell of choice.
- Rex: My terminal of choice, built on libghostty, to manage sessions, tabs and panes.
- Neovim: My text editor of choice for terminal.
- Starship: A minimal, fast, and customizable prompt for any shell.
- Git: My version control of choice.
- Claude Code: Global settings, agents, commands and skills.
- ... and various other tools that boost my productivity!

## Installation

To install the configurations, you need to clone the repository and follow the next steps in this README file.

## Homebrew

On macOS I use Homebrew as my package manager, so here you can find a Brewfile that contains all taps, brews, casks & npm packages that I use. To install the packages, you can run the following command in the terminal.

> [!NOTE]
> Make sure to install Homebrew before running the following commands. You can find more information about Homebrew on their [website](https://brew.sh/).

```shell
brew bundle --file=Brewfile
```

To bring a machine back in line with the Brewfile, I run the following command.

> [!WARNING]
> This uninstalls every package that is not listed in the Brewfile.

```shell
brew bundle cleanup --file=Brewfile --force
```

### Agent machine

`Brewfile.agent` is a smaller package list for a machine that runs agents unattended. It contains the command-line tools and only the few apps such a machine needs. Use it in place of `Brewfile` in the commands above.

```shell
brew bundle --file=Brewfile.agent
```

## GNU Stow

I use GNU Stow to manage my dotfiles. It is a simple tool that symlinks files from one directory to another. This makes it easy to manage dotfiles across multiple systems. To install GNU Stow, you can run the following command in the terminal.

> [!WARNING]
> Make sure that you are in the dotfiles directory before running the following command. This will create symlinks for the dotfiles in the home directory.

```shell
stow .
```

## Fish

I use Fish as my shell, and I have configured it to be as simple and efficient as possible. You can find my Fish configuration in the `.config/fish` directory.

Interactive shells load Starship, Zoxide and abbreviations. Scripts run with `fish -c` still have access to the environment and functions.

- `generate_password` prints 64 characters by default. Pass a length from 1 to 4096, for example `generate_password 15`.
- Run `hash_password` without arguments to enter a password at a masked prompt and print its bcrypt hash.
- `update_all` skips the Brewfile dump if the Git pull or a preceding Homebrew command fails.

### Change default shell

> [!TIP]
> Fish is not installed by default on macOS, so i have installed it using Homebrew. You can find more information about Fish on their [website](https://fishshell.com/).

To change the default shell to Fish, you need to add the following line to the `/etc/shells` file.

```text
/opt/homebrew/bin/fish
```

After adding the line to the `/etc/shells` file, you can run the following command in the terminal to change the default shell to Fish.

```shell
chsh -s /opt/homebrew/bin/fish
```

### Update completions

To update the completions for Fish, you can run the following command in the terminal. This will update the completions for all the installed packages.

```shell
fish_update_completions
```

## Rex

Rex runs on libghostty and has replaced Ghostty as my terminal. Ghostty stays in my heart, though. 👻

The Rex configuration lives in `.config/rex`. `init.lua` loads the custom actions from `actions.lua`, `passwords.lua`, `projects.lua`, `git.lua`, `devserver.lua`, `updates.lua`, `ssh.lua` and `autostart.lua` and binds them in `keys.lua`. All actions also appear in the command palette.

| Shortcut | Action |
| --- | --- |
| `⌘⌥C` | Copy the output of the last command to the clipboard. |
| `⌘⌥⇧C` | Copy the last command together with its output. |
| `⌘P` | Pick a project and switch to its session, creating the session when the project has none. A name that matches no project starts a new one. |
| `⌘⌥P` | Create a project with a git repository, optionally create its origin on GitHub or GitLab, and open it in a new session. |
| `⌘⇧G` | Open lazygit for the focused pane's repository in a floating pane. |
| `⌘⇧K` | Start Claude Code on the left of the focused pane in the same directory. |
| `⌘⇧O` | Open the origin remote of the focused pane's repository in the browser. |
| `⌘⌥O` | Open a port that a program in the session listens on, such as a dev server, in the browser. |
| `⌘⇧D` | Switch to the dotfiles session or create it. |
| `⌘⇧U` | Run `update_all` in a floating pane in the dotfiles session. Press again in that session to hide or show it while it runs. |
| `⌘⌥S` | Pick a host from the ssh configuration and connect to it in a new tab. |
| `⌘⌥⇧S` | Pick a host and connect to it in a pane on the right of the focused one. |
| `⌘⇧S` | Pick a host and connect to it in a new session named after the host. |

Tabs are also named automatically. `autostart.lua` starts `auto-label.lua` in the background once per login. Whenever the focused shell changes its directory, the script names the tab after the repository or directory. While `ssh` runs in the foreground, the tab is named after the user and host instead, such as `root@droneparts`. The user comes from `ssh -G`, so it respects `~/.ssh/config`. If the server sets a terminal title that starts with `user@host`, that title wins. The tab gets its project name back once the connection ends. Tabs you rename yourself keep their name. After editing the script, run Restart Automatic Tab Names from the command palette. Its log is in `~/Library/Logs/rex-auto-label.log`.

Generate Password and Hash Password have no shortcut and run from the command palette. The first copies a random password to the clipboard, the second copies the bcrypt hash of a password, or of the clipboard when the field is left empty.

`⌘⌥O` looks at every terminal of the current session. When the focused pane has exactly one listening port, or the session has only one, it opens as `http://localhost:PORT` right away. Otherwise a list shows each port with its program and tab. Ports of Claude Code are left out. Rex needs a moment to notice a new port, so a server that has only just started may not be listed yet.

The three ssh shortcuts follow the built-in ones: Shift opens a session, as in `⌘⇧N`, and `⌘⇧S` replaces the built-in Toggle Toolbar Layout. The host list comes from `~/.ssh/config` and every file it includes. Patterns such as `*.example.com` are left out. A name that matches no host is passed to `ssh` as typed, such as `user@host`. The terminal closes when the connection ends, but stays open when `ssh` fails within 30 seconds, so the error remains readable.

`resume.lua` adds a resume rule for `ssh`, so a terminal that ran `ssh host` connects again after a Rex restart. Only plain connections with the flags listed in the rule come back, not `ssh host command`.

Rex does not watch the configuration file, so reload it after every change.

```shell
rex config reload
```

The color theme `jjideenschmiede` is based on the colors of the J&J Ideenschmiede logo and lives in `.config/rex/themes`. It is a Ghostty theme file that Rex does not load on its own, so it has to be imported once in the app. Open the command palette, run Import Theme File and select the following file.

```text
~/.config/rex/themes/jjideenschmiede
```

## Neovim

The Neovim configuration lives in `.config/nvim` and needs Neovim 0.12 or newer. Plugins are managed by the built-in `vim.pack`, so no plugin manager has to be installed. On the first start, Neovim clones the plugins and installs the Treesitter parsers, which needs `tree-sitter-cli` from the Brewfile.

| Plugin | Purpose |
| --- | --- |
| `nvim-lspconfig`, `mason.nvim`, `mason-lspconfig.nvim` | Language servers for Go, Zig, PHP, TypeScript, Lua, Python and Terraform. |
| `blink.cmp` | Autocompletion with documentation and signature help. |
| `nvim-treesitter` | Syntax highlighting and indentation. |
| `fzf-lua` | Fuzzy search for files, text, buffers, symbols and diagnostics. |
| `conform.nvim` | Format on save, with the language server as fallback. |
| `gitsigns.nvim` | Git changes in the sign column. |

Mason installs the language servers listed in `lua/lsp.lua` automatically. On a new machine you can also install them right away with the following command.

```shell
nvim --headless -c "MasonInstall basedpyright gopls intelephense lua-language-server terraform-ls typescript-language-server zls" -c "qa"
```

The leader key is `Space`.

| Shortcut | Action |
| --- | --- |
| `<leader>f` | Find files. |
| `<leader>g` | Search text in the project. |
| `<leader>b` | Switch between open buffers. |
| `<leader>s` | Show symbols in the current file. |
| `<leader>d` | Show diagnostics of the workspace. |
| `<leader>r` | Resume the last search. |
| `<leader>l` | Open lazygit in a new tab. |
| `<leader>e` | Show the diagnostic under the cursor. |
| `gd` / `gD` / `gy` | Go to definition, declaration or type definition. |
| `K` | Show documentation under the cursor. |
| `grn` / `gra` / `grr` / `gri` | Rename, code action, references and implementation. |
| `[d` / `]d` | Jump to the previous or next diagnostic. |

To update all plugins, run the following command in Neovim and write the confirmation buffer with `:w`.

```vim
:lua vim.pack.update()
```

## Git

Commits and tags are signed with an SSH key that lives in 1Password. `.gitconfig` points git at `op-ssh-sign`, so 1Password asks for approval whenever a commit is signed. On a new machine, install the 1Password app, enable its SSH agent in the developer settings and make sure the vault contains the key named in `user.signingkey`. Until then, every commit fails.

The public key also has to be registered as a signing key on GitHub and GitLab, otherwise commits show up as unverified. `.config/git/allowed_signers` lets git verify the signatures locally.

```shell
git log --show-signature -1
```

## Git hooks

This repository is public, so a pre-commit hook blocks commits that contain an `autoMode` block in the Claude Code settings, tokens, private keys or passwords. Claude Code only reads `autoMode` from `~/.claude/settings.json`, which is linked to this repository, so a git filter removes the block from every commit while the local file keeps it. To enable both after cloning the repository, run the following commands in the dotfiles directory.

```shell
git config core.hooksPath .githooks
git config filter.strip-automode.clean "jq --indent 2 'del(.autoMode)'"
git config filter.strip-automode.smudge cat
git config filter.strip-automode.required true
```
