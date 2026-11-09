# Login-shell setup. On macOS, Terminal, Ghostty, tmux and editor terminals all
# start login shells, and /etc/zprofile runs path_helper first, which moves the
# system directories back to the front of PATH. So PATH is (re)built here.

[[ -r ~/.exports ]] && source ~/.exports

# Personal bin directories come first so they can override anything else.
# (.exports adds them too, but its Agent Squad block skips ~/.local/bin when it's
# already in PATH, which leaves it behind /usr/bin in nested shells.)
path=(~/bin(N/) ~/.local/bin(N/) $path)
