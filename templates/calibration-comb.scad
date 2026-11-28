// ============================================
// calibration-comb.scad — Print this ONCE, measure it, fill printer-profile.scad
// ============================================
//
// Render:  openscad -o comb.stl templates/calibration-comb.scad
// Print:   same filament, same profile you use for functional parts.
//          No support needed. ~40 minutes on a typical FDM machine.
//
// What comes out:
//   - one 6.00mm test pin, printed standing up on a 16mm base disc (a bare pin,
//     lying down or standing, has too little bed contact and detaches in PETG)
//     A real 6.00mm reference (drill bit shank, steel dowel) beats any printed pin.
//     Reprint only the pin with: openscad -D 'part="pin"' -o pin.3mf calibration-comb.scad
//   - seven holes, each labelled with the clearance it was given
//   - one 20.00mm block for measuring horizontal expansion
//
// What to do with it: see the instructions at the top of printer-profile.scad.

$fn = 64;
eps = 0.01;

// --- Parameters ---
pin_d        = 6.0;      // nominal diameter under test
clearances   = [0.05, 0.10, 0.15, 0.20, 0.25, 0.30, 0.40];
plate_h      = 6;        // thickness the holes go through
hole_pitch   = 16;
margin       = 8;
label_size   = 3.2;
label_depth  = 0.6;
block        = 20.0;     // expansion reference cube edge

plate_w = margin * 2 + hole_pitch * (len(clearances) - 1);
plate_d = 22;

// --- The comb: holes at increasing clearance -------------------------------
module comb() {
    difference() {
        cube([plate_w, plate_d, plate_h]);

        for (i = [0 : len(clearances) - 1]) {
            x = margin + i * hole_pitch;

            // the hole under test
            translate([x, plate_d - 8, -eps])
                cylinder(h = plate_h + 2 * eps, d = pin_d + clearances[i]);

            // the clearance engraved under it, so the part is self-documenting
            // even months later in a drawer
            translate([x, 3.2, plate_h - label_depth])
                linear_extrude(label_depth + eps)
                    text(str(clearances[i]), size = label_size,
                         halign = "center", valign = "baseline",
                         font = "Liberation Sans:style=Bold");
        }

        // nominal diameter engraved on the side
        translate([2, plate_d - 2.2, plate_h - label_depth])
            linear_extrude(label_depth + eps)
                text(str("d=", pin_d), size = 2.6,
                     font = "Liberation Sans:style=Bold");
    }
}

// --- The pin: printed standing up, so it is round in XY like the holes. A bare
// 6mm pin has too little bed contact and gets knocked off, so it stands on a
// wide base disc that also serves as a handle ------------------------------
pin_h      = 14;     // above the base: enough to pass through the plate
pin_base_d = 16;
pin_base_h = 1.2;
module test_pin() {
    cylinder(h = pin_base_h, d = pin_base_d);
    translate([0, 0, pin_base_h - eps])
        cylinder(h = pin_h + eps, d = pin_d);
}

// --- The block: for horizontal expansion --------------------------------
module expansion_block() {
    difference() {
        cube([block, block, 6]);
        translate([block / 2, 2.5, 6 - label_depth])
            linear_extrude(label_depth + eps)
                text("20.00", size = 3, halign = "center",
                     font = "Liberation Sans:style=Bold");
    }
}

// --- Layout -----------------------------------------------------------
part = "all";   // "all", or "pin" to reprint only the test pin

if (part == "pin") {
    test_pin();
} else {
    comb();

    translate([pin_base_d / 2, plate_d + 6 + pin_base_d / 2, 0])
        test_pin();

    translate([plate_w - block, plate_d + 6, 0])
        expansion_block();
}
