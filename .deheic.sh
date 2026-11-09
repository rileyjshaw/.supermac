# deheic [N]: convert the N most recent .heic files in ~/Downloads to optimized
# .jpg (mozjpeg, quality 82), then delete the originals. Sourced by .functions.
deheic() {
	emulate -L zsh
	setopt extended_glob pipe_fail

	case ${1-} in
		-h|--help)
			print 'Usage: deheic [N]'
			print '  Convert the N (default 1) most recent .heic files in ~/Downloads to optimized'
			print '  .jpg (mozjpeg, quality 82), then delete the originals.'
			return 0 ;;
	esac

	local n=${1:-1}
	[[ $n == <1-> ]] || { print -u2 "N must be a positive integer"; return 2; }

	(( $+commands[magick] )) || { print -u2 "need imagemagick (brew install imagemagick)"; return 127; }
	# mozjpeg is keg-only, so the `cjpeg` on PATH is usually libjpeg-turbo's.
	local cjpeg=${HOMEBREW_PREFIX:-/opt/homebrew}/opt/mozjpeg/bin/cjpeg
	[[ -x $cjpeg ]] || { print -u2 "need mozjpeg (brew install mozjpeg)"; return 127; }

	# Newest first (om), at most N of them; case-insensitive extension.
	local -a files=( ~/Downloads/*.(#i)heic(N.om[1,$n]) )
	(( $#files )) || { print "no .heic files found"; return 1; }

	local f out tmp
	for f in $files; do
		out=${f:r}.jpg
		if [[ -e $out ]]; then
			print -u2 "Skipped: ${out:t} already exists"
			continue
		fi
		tmp=$out.partial
		# Only delete the original once the whole pipeline succeeded.
		if magick "$f" ppm:- | $cjpeg -quality 82 -progressive -optimize > "$tmp" && [[ -s $tmp ]] &&
			mv -- "$tmp" "$out"; then
			rm -f -- "$f"
			print "Converted: ${f:t} -> ${out:t}"
		else
			rm -f -- "$tmp"
			print -u2 "Conversion failed: ${f:t} (original kept)"
			return 1
		fi
	done
}
