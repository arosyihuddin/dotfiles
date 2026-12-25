
# ~/.config/fish/config.fish
set -gx fish_greeting '' # keep the prompt clean

fish_add_path "$HOME/.local/bin"

# cargo
set -gx PATH $HOME/.cargo/bin $PATH

# bun
set -gx BUN_INSTALL $HOME/.bun
set -l bun_bin $BUN_INSTALL/bin
if test -d $bun_bin
    if functions -q fish_add_path
        fish_add_path $bun_bin
    end
    if not contains $bun_bin $PATH
        set -gx PATH $bun_bin $PATH
    end
end

# node version management (prefer nvm.fish or fnm)
set -gx nvm_default_version v22.21.0
if type -q fnm
    fnm env --use-on-cd | source
else if type -q nvm
    nvm use default >/dev/null 2>&1
end

if status is-interactive
    alias ls='lsd'
    alias l='ls -l'
    alias la='ls -a'
    alias lla='ls -la'
    alias lt='ls --tree'
    if command -sq starship
        starship init fish | source
    end
end

set -x TERM xterm-256color
set -gx PATH $HOME/go/bin $PATH

# Hyprland plugin builds need Lua 5.5 headers visible to the compiler.
# Optional Lua headers for native plugin builds.
if test -d /usr/include/lua5.5
    if not string match -q "* /usr/include/lua5.5 *" " $C_INCLUDE_PATH "
        set -gx C_INCLUDE_PATH /usr/include/lua5.5 $C_INCLUDE_PATH
    end
    if not string match -q "* /usr/include/lua5.5 *" " $CPLUS_INCLUDE_PATH "
        set -gx CPLUS_INCLUDE_PATH /usr/include/lua5.5 $CPLUS_INCLUDE_PATH
    end
    if not string match -q "* /usr/include/lua5.5 *" " $CPATH "
        set -gx CPATH /usr/include/lua5.5 $CPATH
    end
end

# Optional local tools.
if test -d $HOME/.opencode/bin
    fish_add_path $HOME/.opencode/bin
end
set -gx PATH $PATH /usr/local/bin

# flutter
fish_add_path $HOME/flutter/bin
set -gx ANDROID_AVD_HOME $HOME/.config/.android/avd
set -gx ANDROID_HOME $HOME/Android/Sdk
if type -q zoxide
    zoxide init fish --cmd cd | source
end
