# Spec: `openscad-auto-reconstruct.py` (not implemented)

**Status:** planned, not built. `SKILL.md` must not tell Claude to call this script until it
exists and passes the acceptance tests below.

## Background

Upstream (`andreahaku/openscad_claude_skill`) documented this script in `SKILL.md` as
"Step 1b: Auto-Reconstruction (NEW — recommended for most models)" and in the script table,
but the file was never committed to any branch or commit of that repo. The fork removed the
references (2026-11-28) and keeps this spec instead.

Upstream claimed ">85% accuracy automatically (vs 75% with polygon-only)" for models with
cylindrical features. That number has no published code or test data behind it: treat it as
a target to measure, not a known result.

## Goal

Turn an STL plus the existing analysis outputs into a first-draft **parametric** `.scad`
file: named parameters, one module per zone, real `circle()`s where the mesh has round
features. A human or Claude then refines it. It replaces the step where Claude writes the
first draft by hand from the analysis JSON.

## Interface (as upstream documented it)

```bash
# With pre-computed analysis
python3 scripts/openscad-auto-reconstruct.py model.stl --analysis analysis/ --output src/main.scad

# Run the analysis first, then reconstruct
python3 scripts/openscad-auto-reconstruct.py model.stl --output src/main.scad --run-analysis

# Tighter circle fitting for precision parts (max fit residual, mm)
python3 scripts/openscad-auto-reconstruct.py model.stl --analysis analysis/ \
    --output src/main.scad --circle-threshold 0.3
```

Conventions to keep, matching the other scripts in this fork:
- Paths come in as arguments only (never pasted into generated code); escape any path
  written into the `.scad` source (backslash and double quote).
- `sys.stdout.reconfigure(encoding="utf-8")` at startup (Windows consoles).
- `--run-analysis` runs the existing scripts through `subprocess` with argument lists,
  not shell strings.

## Inputs (formats as produced today)

All in the `--analysis` directory:

| File | Producer | Fields used |
|---|---|---|
| `adaptive-slicing.json` | `openscad-adaptive-slice.py` | `axes[]` (`axis`, `extent`, `transitions`), `features[]` (`axis`, `from`, `to`, `avg_area`, `contours`, `holes`, `type` ∈ `solid` / `shell_or_channel` / `multi_body` / `complex`), `dimensions`, `volume` |
| `profile.json` | `openscad-profile-extract.py --json` | `extrusion_axis`, `extrusion_length`, `stability_score`, `profile_points`, `profile_holes`, `profile_area`, `feature_variations` |
| `primitives.json` | `openscad-stl-reconstruct.sh` | list of `plane` (`normal`, `centroid`, `area`) and `cylinder` (`axis`, `radius`, `center`, `axis_min`, `axis_max`, `csg_operation`) |
| `mesh-info.json` | `openscad-stl-reconstruct.sh` | `bounds_min`, `bounds_max`, `dimensions`, `volume`, `watertight` |

`features[].from` / `to` are slice positions along that axis. Reading the slicer code, they
look like absolute model coordinates (slicing starts from `mesh.bounds`); confirm on a part
whose bounding box does not start at 0 before relying on it.

## Pipeline

1. **Choose the build axis.** Follow the decision tree already in `SKILL.md` (Reconstruct,
   "axis selection"): stability-score axis for clean extrusions, thinnest axis when there
   are diagonal features.
2. **Zones.** Take the `features[]` on the build axis, in order. Merge neighbouring zones
   whose profiles are equal within tolerance (same contour and hole count, area within a few
   percent).
3. **Profile per zone.** Slice the mesh (trimesh `section` + shapely `polygonize`, as the
   existing scripts do) at the middle of each zone, and at both ends for transition zones.
4. **Fit primitives in 2D.** For each ring of the profile, try a least-squares circle; accept
   it when the max residual is ≤ `--circle-threshold`. Then try arcs on runs of points,
   joined by straight segments. Keep anything that fails as `polygon()` points. Use
   `primitives.json` cylinders to seed or confirm hole centres and radii.
5. **Emit modules.**
   - Constant zone → `linear_extrude(height = zone_len) zone_N_profile();`
   - Transition zone, **convex only** → `hull()` of the two end profiles as thin slabs.
     Concave transitions must not use `hull()` (it fills concavities): fall back to dense
     slabs, as `SKILL.md` already warns.
   - Holes on the build axis → `difference()` with `circle()`s; cross holes from
     `primitives.json` cylinders with `csg_operation = difference`.
6. **Assemble.** A parameters block at the top (named sizes rounded to sensible values:
   0.1 mm, or standard sizes such as M3 clearance holes), then the modules, then one
   `union()` positioning them along the build axis. Follow the file layout in `SKILL.md`
   ("File Structure Convention") and use `printable-lib.scad` where a feature matches one
   of its modules.
7. **Self-check.** Render the output, run `openscad-stl-compare.sh` against the input, and
   print the accuracy figure and the zones with the largest error.

## Acceptance tests

Build a small test set of STLs with known source `.scad`:
- `templates/bracket.scad` (L-bracket, fillet, two holes)
- `templates/enclosure.scad` (shell, cavities)
- a plain extrusion with round holes (should come back almost exact)
- one part with a diagonal strut, and one with a concave transition

For each, report the volume error and the A−B / B−A error volumes from
`openscad-stl-compare.sh`, plus whether the recovered holes and main sizes match the source
parameters. Record the results in this file. Only re-add the "Auto-Reconstruction" step to
`SKILL.md`, with the measured numbers instead of upstream's 85% claim, once the test set
passes at an agreed threshold.

## Out of scope

Organic or sculpted meshes (no meaningful parametric form), threads, text, and recovering the
original designer's parameter names.
