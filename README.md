# rileyjshaw’s dotfiles

Things I've written or picked up over the years, mashed up with selections from [mathiasbynens](https://github.com/mathiasbynens/dotfiles.git)'s dotfiles!

I use a Mac with zsh, [Ghostty](https://ghostty.org), tmux and stuff.

- New Mac: `./setup.sh` once, then `./bootstrap.sh`.
- After pulling changes: `./bootstrap.sh`. It links the dotfiles into `~`, installs anything missing from the `Brewfile`, and moves any file it replaces to `~/.supermac-backups/`.

The dotfiles in `~` are symlinks into this repo, so editing either one edits the same file, and `git status` shows it.

## Layout

| File | Purpose |
| --- | --- |
| `.zshenv` | Every zsh, including scripts. Kept tiny. |
| `.zprofile` | Login shells: loads `.exports` (PATH, environment). |
| `.zshrc` | Interactive shells: options, keys, completion, fzf, prompt, plugins. |
| `.aliases`, `.exports` | Shared with the bash fallback (`.bash_profile`), so kept POSIX. |
| `.functions`, `.navigation`, `.mort`, `.deheic.sh` | zsh functions. |
| `.config/` | Starship prompt, Ghostty. |
| `bin/` | Scripts, linked into `~/bin`: `update` (macOS, Homebrew, mise, uv and pnpm, then Time Machine exclusions), `gist-backup`, `now-playing` (tmux). |
| `Brewfile` | Every Homebrew package, app and font. Third-party taps are marked `trusted: true`, which Homebrew 7 requires. `brew bundle cleanup` lists what's installed but not listed. |
| `configs/` | Things bootstrap installs elsewhere: mise's versions, Touch ID for sudo, Karabiner, the gist backup launchd job, heptapod's rules for what Time Machine skips. |

Languages: [mise](https://mise.jdx.dev) picks Node, pnpm and Python versions per project (following `.nvmrc`) through shims, so shells don't load anything for it. [uv](https://docs.astral.sh/uv/) runs Python projects and tools; pnpm is the package manager for new JS projects.

Keep things off GitHub in gitignored files, which bootstrap links into `~` too: `.secrets` (sourced by every shell) and `.birthday` (for `.daysalive.sh`). For machine-specific shell tweaks, use `~/.zshrc.local`.

Licensed under MIT for maximum enjoyment.
