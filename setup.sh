#!/bin/zsh
# Setup script for a new Mac; should only have to run this once. Then run
# ./bootstrap.sh to link the dotfiles into place.
#
# Partly from https://github.com/mathiasbynens/dotfiles/blob/master/brew.sh

SUPERMAC=${0:A:h} # This script's directory.

# Ask for the administrator password upfront.
sudo -v

# Keep-alive: update existing `sudo` time stamp until the script has finished.
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

# Prevent the startup sound (Apple silicon and macOS 11+).
sudo nvram StartupMute=%01

# Avoid creation of .DS_Store and AppleDouble files.
# on network volumes.
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
# on USB volumes.
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

# Time Machine skips Downloads (it already skips the Trash).
sudo tmutil addexclusion -p ~/Downloads

# Homebrew, then everything in the Brewfile: apps, command-line tools and fonts.
if ! command -v brew >/dev/null; then
	/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv zsh)"
brew update
brew bundle install --file=$SUPERMAC/Brewfile
brew services start postgresql@16

mkdir -p ~/code

# zsh is macOS's default shell; make sure it's the login shell.
[[ $SHELL == */zsh ]] || chsh -s /bin/zsh

# Install tpm for tmux.
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm

# Install Vundle for Vim.
git clone https://github.com/VundleVim/Vundle.vim.git ~/.vim/bundle/Vundle.vim

# Configure git.
git config --global user.email rileyjshaw@gmail.com
git config --global user.name "Riley Shaw"
git config --global core.editor vim
git config --global pull.rebase true
git lfs install
gh auth login
gh config set editor vim

# Language runtimes: mise for Node, pnpm and Python versions (it follows each
# project's .nvmrc); uv for Python projects. The Brewfile installed the uv
# command-line tools; the npm ones are pnpm globals. No Ruby.
mkdir -p ~/.config/mise
ln -sf $SUPERMAC/configs/mise/global.toml ~/.config/mise/config.toml
mise install
export PATH="$HOME/.local/share/mise/shims:$PATH" PNPM_HOME="$HOME/Library/pnpm"
export PATH="$PNPM_HOME/bin:$PATH"
pnpm add --global yarn@1 npm-check-updates wrangler http-server tldr glyphhanger @playwright/cli

# Remap caps lock -> hyper key, etc.
mkdir -p ~/.config/karabiner
cp $SUPERMAC/configs/karabiner-elements/karabiner.json ~/.config/karabiner/

# Remove outdated versions from the cellar.
brew cleanup

# The gist backup (bin/gist-backup) uses gh's login from above; bootstrap.sh
# schedules it. Terminal colors live in Ghostty's config (.config/ghostty).

echo "Woo! You're done setup. Now run ./bootstrap.sh" | cowsay | lolcat
