# Read by every zsh, including scripts and `zsh -c`. Keep it tiny: anything slow
# here slows down every script. Interactive setup lives in .zshrc.

# Keep PATH and fpath free of duplicates. Nested shells (tmux panes, `exec zsh`)
# re-run the setup, and with -U the newest entry wins and old copies are dropped.
typeset -U path fpath

# Rust toolchain (rustup installs ~/.cargo/env).
[[ -r $HOME/.cargo/env ]] && source "$HOME/.cargo/env"
