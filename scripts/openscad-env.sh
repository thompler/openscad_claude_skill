#!/usr/bin/env bash
# openscad-env.sh — Sourced by the skill scripts: sets $OPENSCAD (the binary to call) and exports
# OPENSCADPATH. $OPENSCAD_BIN is only an optional override input; do not call it.
# Works on macOS, Linux and Windows (Git Bash / MSYS2).

# Resolution order: $OPENSCAD_BIN, `openscad` on PATH, the Windows installs (nightly first,
# because it has the Manifold backend), then the Homebrew default.
_find_openscad() {
    local p
    if command -v openscad >/dev/null 2>&1; then
        command -v openscad
        return
    fi
    # On Windows use openscad.com: openscad.exe is a GUI binary and drops console output.
    for p in "/c/Program Files/OpenSCAD (Nightly)/openscad.com" \
             "/c/Program Files/OpenSCAD/openscad.com"; do
        if [[ -x "$p" ]]; then
            echo "$p"
            return
        fi
    done
    echo /opt/homebrew/bin/openscad
}
OPENSCAD="${OPENSCAD_BIN:-$(_find_openscad)}"

# Let generated .scad files resolve `use <printable-lib.scad>` from any directory:
# OpenSCAD does NOT expand ~, so a tilde path in a source file silently fails to
# find the library. OPENSCADPATH is the supported way to add a search root.
_SKILL_TEMPLATES="$(cd "$(dirname "${BASH_SOURCE[0]}")/../templates" && pwd)"

# A path a native program can open. Git Bash paths (/c/Users/...) only get translated when
# passed as plain arguments, not when written into a .scad file or a Python string.
native_path() {
    if command -v cygpath >/dev/null 2>&1; then
        cygpath -m "$1"
    else
        echo "$1"
    fi
}

_PATH_SEP=":"
# A native Windows OpenSCAD reads OPENSCADPATH as Windows paths separated by ';'.
if command -v cygpath >/dev/null 2>&1; then
    _SKILL_TEMPLATES="$(cygpath -w "$_SKILL_TEMPLATES")"
    _PATH_SEP=";"
fi
export OPENSCADPATH="${OPENSCADPATH:+$OPENSCADPATH$_PATH_SEP}$_SKILL_TEMPLATES"

# Python output in UTF-8: Windows consoles default to a code page that cannot encode mm³ or →
export PYTHONIOENCODING=utf-8
