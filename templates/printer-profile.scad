// ============================================
// printer-profile.scad — Measured behaviour of THE printer you actually own
// Included automatically by printable-lib.scad
// ============================================
//
// WHY THIS FILE EXISTS
//
// Generating a part takes seconds. Finding out that the 5mm hole does not accept
// a 5mm bolt takes a whole print cycle — 30 to 60 minutes. That single number is
// where the time goes, not the modelling.
//
// Generic clearance values are a guess about someone else's printer. The values
// below become real after you print templates/calibration-comb.scad ONCE and
// measure it. From then on every quick part fits on the first print.
//
// HOW TO CALIBRATE (once, ~40 minutes of printing, 5 minutes of measuring)
//
//   1. openscad -o comb.stl templates/calibration-comb.scad
//   2. Print it with the filament and profile you use for functional parts.
//   3. Take the 6.00mm test pin (printed alongside) and try it in each hole.
//      Read the label under the hole that behaves the way you want:
//        - press : goes in with force, stays put without glue
//        - close : goes in by hand, no wobble          <- the everyday default
//        - slide : moves freely, no play worth naming
//        - loose : drops in, obvious play
//   4. Measure the 20.00mm calibration block with a caliper, on X and on Y.
//   5. Write the numbers below and set profile_measured = true.
//
// UNTIL THEN the values are declared defaults, not measurements. The skill says
// so out loud whenever it emits a part that depends on a fit.

// --- Provenance -----------------------------------------------------------
profile_measured = true;           // set true only after the comb is printed and measured
profile_printer  = "Bambu Lab P1S";
profile_filament = "PETG";         // clearances differ per material: PLA != PETG != ABS
profile_nozzle   = 0.4;
profile_date     = "2026-11-28";   // YYYY-MM-DD of the measurement

// --- Clearances (mm added to a hole diameter to reach the wanted fit) -----
// Measured as: hole_that_worked - 6.00
// 2026-11-28, PETG: the printed test pin measured 5.94mm, not 6.00. Holes that fit it:
// press 0.05, close 0.10, slide 0.15, loose 0.20. The values below add the 0.06 the pin
// was under, so they are right for TRUE-SIZE parts (metal bolts, rods, bearings).
// For a printed part going into a printed hole, both print small: use the raw labels,
// i.e. subtract 0.06 from these. Test resolution is the 0.05 comb step.
clearance_press  = 0.11;
clearance_close  = 0.16;
clearance_slide  = 0.21;
clearance_loose  = 0.26;

// --- Horizontal expansion -------------------------------------------------
// How much wider the printer makes a part than the model says, per side.
// Measured as: (measured_block - 20.00) / 2. Positive means it prints fat.
// Holes come out that much SMALLER, which is why they need clearance at all.
// 2026-11-28, PETG: mid-face X 19.87, Y 19.92 (near corners 19.98 / 19.99).
// Recorded only: no script or library module reads this value yet.
xy_expansion = -0.05;

// --- Print constraints ----------------------------------------------------
// Used by the deterministic pre-flight gate before any render is looked at.
min_wall        = 1.2;   // thinnest wall that survives FDM
min_floor       = 0.8;
max_overhang    = 45;    // degrees from vertical, beyond which support is needed
bed_size        = [256, 256, 256];   // Bambu Lab P1S build volume (manufacturer spec)
