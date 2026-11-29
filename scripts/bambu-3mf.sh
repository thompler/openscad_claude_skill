#!/usr/bin/env bash
# Turn an OpenSCAD 3MF into a Bambu Studio project 3MF with print settings embedded.
# Bambu Studio then opens it without "The 3mf is not from Bambu Lab" and with the
# printer, process, filament, plate and support already set.
#
# Usage: bambu-3mf.sh <in.3mf> [out.3mf] [--plate "Textured PEI Plate"] [--support tree|normal]
#                     [--machine NAME] [--process NAME] [--filament NAME]
# out defaults to in (replaced). Presets default to those selected in Bambu Studio.
# The part is centred on the plate without rotation (arrange, rotations off).
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
in="${1:?usage: bambu-3mf.sh <in.3mf> [out.3mf] [options]}"; shift
out="$in"
if [[ $# -gt 0 && "$1" != --* ]]; then out="$1"; shift; fi

plate=""; support=""; preset_args=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --plate)   plate="$2"; shift 2 ;;
        --support) support="$2"; shift 2 ;;
        --machine|--process|--filament) preset_args+=("$1" "$2"); shift 2 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done

bin="${BAMBU_STUDIO_BIN:-}"
if [[ -z "$bin" ]]; then
    for c in "/c/Program Files/Bambu Studio/bambu-studio.exe" \
             "/Applications/BambuStudio.app/Contents/MacOS/BambuStudio" \
             "$(command -v bambu-studio 2>/dev/null || true)"; do
        [[ -n "$c" && -x "$c" ]] && { bin="$c"; break; }
    done
fi
[[ -n "$bin" ]] || { echo "Bambu Studio not found; set BAMBU_STUDIO_BIN" >&2; exit 1; }

work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
resolved="$(python3 "$here/bambu-resolve-presets.py" "$work" "${preset_args[@]}")" || exit 1
mapfile -t presets < <(printf '%s\n' "$resolved" | tr -d '\r')

opts=(--load-settings "${presets[0]};${presets[1]}" --load-filaments "${presets[2]}"
      --arrange 1 --allow-rotations=0)
[[ -n "$plate" ]] && opts+=(--curr-bed-type "$plate")
if [[ -n "$support" ]]; then
    opts+=(--enable-support --support-type "${support}(auto)")
fi

abs() { (cd "$(dirname "$1")" && echo "$(pwd)/$(basename "$1")"); }
in_abs="$(abs "$in")"; out_abs="$(abs "$out")"
cp "$in_abs" "$work/in.3mf"

# The CLI exits 0 even on failure: check result.json and the output file instead.
(cd "$work" && "$bin" "${opts[@]}" --export-3mf "$work/out.3mf" "$work/in.3mf" >/dev/null 2>&1) || true
err="$(grep -o '"error_string": "[^"]*' "$work/result.json" 2>/dev/null | cut -d'"' -f4 || true)"
if [[ ! -s "$work/out.3mf" || "$err" != "Success." ]]; then
    echo "Bambu Studio CLI failed: ${err:-no result.json}" >&2; exit 1
fi
mv "$work/out.3mf" "$out_abs"
names="$(python3 -c 'import json,sys; print(" | ".join(json.load(open(p))["name"] for p in sys.argv[1:]))' "${presets[@]}")"
echo "Bambu project 3MF: $out"
echo "  $names${plate:+ | $plate}${support:+ | $support support}"
