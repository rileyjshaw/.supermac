# Interactive zsh setup. Environment variables and PATH live in .exports (loaded
# by .zprofile). To see where startup time goes: ZPROF=1 zsh -i -c exit
[[ -n ${ZPROF-} ]] && zmodload zsh/zprof

# --- Options ------------------------------------------------------------------
setopt auto_cd               # type a directory's name to cd into it (bash: autocd)
setopt no_case_glob          # case-insensitive globbing (bash: nocaseglob)
setopt interactive_comments  # allow `# comments` at the prompt, as bash does
setopt no_nomatch            # leave unmatched globs alone, as bash does (`pip install foo[bar]`)
setopt no_beep
setopt complete_in_word always_to_end

# History. Like the bash setup: a big history that skips duplicates and commands
# that start with a space. Each shell appends as it goes, so tmux panes don't
# overwrite each other's history.
HISTFILE=${ZDOTDIR:-$HOME}/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt extended_history inc_append_history hist_ignore_dups hist_ignore_space hist_reduce_blanks hist_fcntl_lock

# --- Keys (ported from .inputrc) ------------------------------------------------
bindkey -e  # emacs keys. Without this, zsh switches to vi mode because EDITOR=vim.

# Up/Down search history for whatever is already typed.
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
for k in '^[[A' '^[OA'; do bindkey $k up-line-or-beginning-search; done
for k in '^[[B' '^[OB'; do bindkey $k down-line-or-beginning-search; done
for k in '^[[H' '^[OH' '^[[1~'; do bindkey $k beginning-of-line; done
for k in '^[[F' '^[OF' '^[[4~'; do bindkey $k end-of-line; done
unset k
bindkey '^[[3~' delete-char      # Fn-Delete
bindkey '^[[3;3~' kill-word      # Alt-Fn-Delete deletes the next word
bindkey '^[[Z' reverse-menu-complete  # Shift-Tab

# --- Completion ---------------------------------------------------------------
zmodload zsh/complist
autoload -Uz compinit
# A full compinit (security check + rebuilding the cache) costs ~100ms, so it runs
# at most once a day. After installing something with new completions:
#   rm ~/.zcompdump && exec zsh
() {
	setopt local_options extended_glob
	local dump=${ZDOTDIR:-$HOME}/.zcompdump
	if [[ -n $dump(#qN.mh-24) ]]; then
		compinit -C -d $dump
	else
		compinit -i -d $dump && touch $dump
	fi
	# Precompile the dump for the next shell; zsh only uses the compiled copy while
	# it's newer than the dump. Written under a temporary name and renamed, so panes
	# starting at the same moment can't leave a half-written file.
	if [[ ! $dump.zwc -nt $dump ]]; then
		{ zcompile -R -- $dump.$$.zwc $dump && mv -f -- $dump.$$.zwc $dump.zwc } &!
	fi
}
setopt menu_complete  # the first Tab inserts the first match; more Tabs cycle (was TAB: menu-complete)
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'  # case-insensitive (was completion-ignore-case)
zstyle ':completion:*' list-colors ''
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path ${XDG_CACHE_HOME:-$HOME/.cache}/zsh
bindkey -M menuselect '^[[Z' reverse-menu-complete
LISTMAX=200  # ask before listing more than 200 matches (was completion-query-items)

# --- Aliases and functions ------------------------------------------------------
for file in ~/.{aliases,functions,navigation,secrets}; do
	[[ -r $file ]] && source $file
done
unset file

# --- fzf: Ctrl-R history, Ctrl-T files, Alt-C directories, `**<Tab>` completion ---
# Homebrew's shell files are sourced directly; `source <(fzf --zsh)` would start fzf
# in every new shell. Only at a real terminal: shells that tools start with -i but no
# terminal would otherwise print "can't change option: zle".
if [[ -t 0 && -t 1 && -r ${HOMEBREW_PREFIX:-/opt/homebrew}/opt/fzf/shell/key-bindings.zsh ]]; then
	if (( $+commands[rg] )); then
		# ripgrep lists files fast and skips anything .gitignored, like node_modules.
		export FZF_DEFAULT_COMMAND='rg --files --hidden --glob "!.git"'
		export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
	fi
	source ${HOMEBREW_PREFIX:-/opt/homebrew}/opt/fzf/shell/completion.zsh
	source ${HOMEBREW_PREFIX:-/opt/homebrew}/opt/fzf/shell/key-bindings.zsh
fi

# --- Language runtimes -------------------------------------------------------------
# mise picks Node, pnpm and Python versions per project through shims on PATH (set
# in .exports; versions in ~/.config/mise/config.toml), so nothing loads here and
# new shells pay nothing for it. Python projects use uv. There's no Ruby: nothing
# in ~/code needs it (`mise use ruby@3.4` adds it to a project if one ever does).

# Google Cloud SDK completion (its PATH entry is in .exports)
[[ -r ~/google-cloud-sdk/completion.zsh.inc ]] && source ~/google-cloud-sdk/completion.zsh.inc

# --- Prompt -------------------------------------------------------------------
# Starship (config: ~/.config/starship.toml) replaces the old bash prompt, which
# ran ~15 git commands per prompt: 2+ seconds in big repos.
if (( $+commands[starship] )); then
	eval "$(starship init zsh)"
	# Starship always sets a right-side prompt too, which runs starship a second time
	# for every prompt (~7ms). starship.toml has no right_format, so drop it. (Delete
	# this line if you ever add one.)
	RPROMPT=''
else
	# Minimal stand-in until `brew install starship`
	PROMPT='%B%F{68}%~%f%b %F{68}⋄%f '
	PROMPT2='%F{209}→%f '
fi

# Window title: the current directory, or run `export title=foo` to pin it.
_supermac_title() { print -rn -- $'\e]0;'"${title:-${(%):-%~}}"$'\a' }
autoload -Uz add-zsh-hook
add-zsh-hook precmd _supermac_title

# --- Plugins (brew install zsh-autosuggestions zsh-syntax-highlighting) ---------
_zsh_share=${HOMEBREW_PREFIX:-/opt/homebrew}/share
# Bind autosuggestions' widgets once instead of before every prompt (~10ms each).
# Safe with zsh-syntax-highlighting 0.8+ on zsh 5.9, which hooks redraws rather than
# wrapping widgets.
ZSH_AUTOSUGGEST_MANUAL_REBIND=1
[[ -r $_zsh_share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
	source $_zsh_share/zsh-autosuggestions/zsh-autosuggestions.zsh
# Syntax highlighting has to load after everything else.
[[ -r $_zsh_share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
	source $_zsh_share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
unset _zsh_share

# Machine-specific settings that shouldn't be in git.
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local

# Ghostty: offer a tmux session in each new terminal.
# Only for a person at a terminal: never for `zsh -c` or shells that tools start.
if [[ $TERM_PROGRAM == ghostty && -z ${TMUX-} && -z ${ZSH_EXECUTION_STRING-} ]] &&
	[[ -o login && -o interactive && -t 0 && -t 1 ]] && (( $+commands[tmux] )); then
	tmux-pick
fi

[[ -n ${ZPROF-} ]] && zprof
return 0
