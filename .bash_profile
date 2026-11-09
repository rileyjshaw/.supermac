# zsh is the main shell now (see .zshrc). This keeps `bash -l` usable, with the
# same PATH, aliases and secrets and a plain version of the prompt.
[ -r ~/.exports ] && . ~/.exports
[ -r ~/.secrets ] && . ~/.secrets

case $- in
	*i*)
		[ -r ~/.aliases ] && . ~/.aliases
		HISTSIZE=32768
		HISTFILESIZE=32768
		HISTCONTROL=ignoreboth
		shopt -s histappend
		PS1='\[\e[1;38;5;68m\]\w\[\e[0m\] \[\e[38;5;68m\]⋄\[\e[0m\] '
		;;
esac
