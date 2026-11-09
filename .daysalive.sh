#!/bin/zsh -f
# Days alive, and that as a share of 80 years, eg. "12453 is 43%".
# Used by `mort` and the tmux status line. Your birth date (YYYY-MM-DD) lives in
# ~/.birthday, kept out of git; prints nothing if that file is missing.

zmodload zsh/datetime
[[ -r ~/.birthday ]] || exit 0
TZ=UTC strftime -r -s birth '%Y-%m-%d' "$(<~/.birthday)" 2>/dev/null || exit 1

days=$(( (EPOCHSECONDS - birth) / 86400 ))
# 80 years is 29220 days; adding half of that rounds to the nearest percent.
print "$days is $(( (days * 100 + 14610) / 29220 ))%"
