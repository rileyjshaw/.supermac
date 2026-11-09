#!/bin/zsh
# Links these dotfiles into ~ and sets up the pieces that live elsewhere: Homebrew
# packages (Brewfile), language runtimes, Touch ID for sudo, Karabiner, the gist
# backup job, tmux and vim plugins. Safe to re-run.
# Usage: ./bootstrap.sh [-f|--force]   (-f answers yes to every prompt)

emulate -R zsh
setopt pipe_fail extended_glob
cd "${0:A:h}" || exit 1
repo=$PWD

force=false
[[ ${1-} == (-f|--force) ]] && force=true

confirm() {
	$force && return 0
	read -q "?$1 (y/n) "
	local answer=$?
	print
	return $answer
}

if [[ -n $(git status --porcelain) ]]; then
	print "Uncommitted changes in $repo, so skipping git pull."
else
	git pull --ff-only || print -u2 "git pull failed; carrying on with the local copy."
fi

confirm "Link these dotfiles into your home directory? (files they replace go to ~/.supermac-backups)" || exit 0
backup=~/.supermac-backups/$(date +%Y%m%d-%H%M%S)
# Backups can include private files like .secrets, so only you can open the folder.
mkdir -p ~/.supermac-backups && chmod 700 ~/.supermac-backups

# Dotfiles are symlinks into this repository, so an edit in either place changes the
# same file and shows up in `git status`. Anything a link replaces moves to $backup.
link() {  # link <path in the repo> [<path under ~>, default: the same]
	local src=$repo/$1 dest=~/${2:-$1}
	[[ -e $src ]] || return 0
	[[ -L $dest && ${dest:A} == ${src:A} ]] && return 0
	if [[ -e $dest || -L $dest ]]; then
		mkdir -p $backup/${${2:-$1}:h} && mv -- $dest $backup/${2:-$1}
	fi
	mkdir -p ${dest:h} && ln -s -- $src $dest && print "linked ~/${2:-$1}"
}
# Every file in the repository except these, plus the gitignored local files.
skip=(README.md LICENSE.md Brewfile setup.sh bootstrap.sh .gitignore .editorconfig 'configs/*' 'external/*')
for file in ${(f)"$(git ls-files --cached --others --exclude-standard)"} .secrets .birthday; do
	[[ $file == (${(j:|:)~skip}) ]] && continue
	link $file
done
link configs/mise/global.toml .config/mise/config.toml
link configs/heptapod/rules .heptapod/rules  # what `update` keeps out of Time Machine
# Private: readable by you only, wherever they're linked from.
chmod 600 .secrets .birthday 2>/dev/null

# Karabiner replaces its config file when it saves, which would break a link, so it
# gets a copy. Back up the live one if it differs.
karabiner=~/.config/karabiner/karabiner.json
mkdir -p ${karabiner:h}
if [[ -f $karabiner ]] && ! cmp -s configs/karabiner-elements/karabiner.json $karabiner; then
	mkdir -p $backup/.config/karabiner && cp $karabiner $backup/.config/karabiner/
fi
cp configs/karabiner-elements/karabiner.json $karabiner

# Homebrew packages: adds anything in the Brewfile that's missing. Never upgrades or
# removes; `brew bundle cleanup` lists what's installed but not in the Brewfile.
if (( $+commands[brew] )) && ! brew bundle check --file=Brewfile --no-upgrade >/dev/null 2>&1; then
	print "Missing from this Mac:"; brew bundle check --file=Brewfile --no-upgrade --verbose 2>&1 | grep '^→'
	confirm "Install them with Homebrew?" && brew bundle install --file=Brewfile --no-upgrade
	rehash  # so the steps below see commands that were just installed, like mise
fi

# Language runtimes. mise installs its own Node 24, pnpm 12 and Python 3.13 (about
# 60 MB); other versions a project pins install the first time they're used.
# The npm commands you use are pnpm globals, which outlive any one Node version.
# (Agent Squad's Research runs playwright-cli.) The Python ones are uv tools, which
# the Brewfile lists, so the Homebrew step above installs them.
if (( $+commands[mise] )) && confirm "Set up mise (Node, pnpm, Python) and the pnpm tools?"; then
	mise -C ~ install
	mise -C ~ reshim
	PNPM_HOME=~/Library/pnpm PATH=~/Library/pnpm/bin:$PATH mise -C ~ exec -- pnpm add --global \
		yarn@1 npm-check-updates wrangler http-server tldr glyphhanger @playwright/cli ||
		print -u2 "pnpm global install failed"
fi

# Touch ID for sudo, inside tmux too. /etc/pam.d/sudo_local survives macOS updates;
# with Touch ID unavailable (SSH, lid closed) sudo asks for the password as before.
# Like the login shell step below, it needs your password, so it's skipped with
# instructions when nobody is at a terminal (say, when an agent runs this script).
if [[ -r /opt/homebrew/lib/pam/pam_reattach.so ]] && ! cmp -s configs/pam/sudo_local /etc/pam.d/sudo_local; then
	if [[ ! -t 0 ]]; then
		print "Skipped Touch ID for sudo (needs your password). In a terminal, run:"
		print "  sudo install -m 444 -o root -g wheel $repo/configs/pam/sudo_local /etc/pam.d/sudo_local"
	elif confirm "Use Touch ID for sudo? (asks for your password once)"; then
		[[ -f /etc/pam.d/sudo_local ]] && mkdir -p $backup/etc && cp /etc/pam.d/sudo_local $backup/etc/
		sudo install -m 444 -o root -g wheel configs/pam/sudo_local /etc/pam.d/sudo_local &&
			print "Touch ID for sudo is on. Try it: sudo -k; sudo true"
	fi
fi

# Login shell. $SHELL is only updated at the next login, so ask the system.
if [[ $(dscl . -read /Users/$(id -un) UserShell 2>/dev/null) != *'/zsh' ]]; then
	if [[ ! -t 0 ]]; then
		print "Skipped making zsh your login shell (needs your password). In a terminal, run: chsh -s /bin/zsh"
	elif confirm "Make zsh your login shell? (asks for your password)"; then
		chsh -s /bin/zsh
	fi
fi

# Gist backup: a launchd job replaces the old gister cron job.
label=com.rileyjshaw.gist-backup
plist=~/Library/LaunchAgents/$label.plist
mkdir -p ${plist:h}
cp configs/launchd/$label.plist $plist
launchctl bootout gui/$UID/$label 2>/dev/null
launchctl bootstrap gui/$UID $plist && print "Gist backup scheduled (Tue/Thu 18:00)."
if crontab -l 2>/dev/null | grep -q 'gister sync'; then
	crontab -l | grep -v 'gister sync' | crontab - && print "Removed the old gister cron job."
fi

# tmux plugins: install new ones, remove ones no longer listed (tmux-spotify).
[[ -d ~/.tmux/plugins/tpm ]] || git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
~/.tmux/plugins/tpm/bin/install_plugins
~/.tmux/plugins/tpm/bin/clean_plugins
[[ -n ${TMUX-} ]] && tmux source-file ~/.tmux.conf

# vim plugins
[[ -d ~/.vim/bundle/Vundle.vim ]] && vim +PluginInstall +qall

# Bring bash history into zsh, so ↑ and Ctrl-R still find old commands.
if [[ -s ~/.bash_history && ! -e ~/.supermac-backups/.bash-history-imported ]] &&
	confirm "Copy your bash history into zsh's history?"; then
	mkdir -p $backup && cp ~/.zsh_history $backup/.zsh_history 2>/dev/null
	# Interactive (so `print -s` records history) but without rc files or a
	# HISTFILE, so nothing else writes the file. `print -s` stores each line in
	# zsh's own encoding; `fc -R` on a bash file would garble some Unicode.
	zsh -fic 'unset HISTFILE; HISTSIZE=200000 SAVEHIST=200000; setopt extended_history
		[[ -r ~/.zsh_history ]] && fc -R ~/.zsh_history
		while IFS= read -r line; do [[ -n $line ]] && print -sr -- "$line"; done < ~/.bash_history
		fc -W ~/.zsh_history' &&
		touch ~/.supermac-backups/.bash-history-imported && print "Imported bash history."
fi

# Agent Squad bakes its Node path into its launchd jobs when its setup runs.
if grep -q '/\.nvm/' ~/Library/LaunchAgents/org.agent-squad.controller.plist 2>/dev/null; then
	print "Agent Squad still runs Node from nvm. To move it to mise's Node 24, run \`squad setup\`, then \`squad services install\` while no T3 chat is working."
fi

[[ -d $backup ]] && print "Replaced files are in $backup."
print "Done. Open a new terminal, or run: exec zsh -l"
