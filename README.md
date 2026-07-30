# Emacs configuration

This repository contains the source configuration needed to recreate the
setup. Downloaded packages, compiled files, parser binaries, histories, and
machine-local settings are intentionally excluded.

## Requirements

- Emacs 29 or newer (tree-sitter and `use-package` are built in)
- Git, a C compiler, and the tools needed to build tree-sitter grammars
- Language servers used by Eglot, installed separately on each machine
- IBM Plex Mono is optional; Emacs falls back to its default font

## Install

Clone the repository as the Emacs configuration directory:

```sh
git clone <repository-url> ~/.config/emacs
```

On first startup, Emacs refreshes the GNU ELPA, NonGNU ELPA, and MELPA package
indexes and installs every package in `my/package-list` in `init.el`.

If a machine needs a special PATH, executable location, font, or other local
setting, copy `local.el.example` to `local.el` and edit it:

```sh
cp local.el.example local.el
```

`local.el` and `custom-file.el` are not tracked. Stable settings that should
sync between devices belong in `init.el`; temporary Customize values and
host-specific settings do not.

Tree-sitter parsers are platform-specific compiled artifacts and are not
tracked. Install a configured grammar from Emacs with:

```text
M-x treesit-install-language-grammar
```

Language servers are also external dependencies. For the currently configured
languages, install the appropriate C, Rust, and TypeScript/TSX servers using
the operating system's package manager.

## Reproducibility

The repository reproduces the declared configuration and package set. It does
not pin exact ELPA/MELPA package versions: built-in `package.el` has no package
lockfile and installs the current archive versions. For day-to-day syncing this
keeps generated and platform-specific files out of Git while allowing a clean
machine to bootstrap itself.

Files that should normally be committed:

- `.gitignore`
- `README.md`
- `init.el`
- `local.el.example`
- hand-written files under `lisp/`, if added later

Everything else in the current directory is either generated state or
machine-specific data and is covered by `.gitignore`.
