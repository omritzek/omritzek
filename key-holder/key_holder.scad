// Round key holder: two plates joined by a separate printed threaded stud.
// The stud is printed lying down, so its layers run along its length -
// much stronger in bending than a rod printed standing up.
//
// Assembly: screw the stud into plate A, slide the keys on, screw plate B on
// until it seats against the stud's shoulder.
//
// All dimensions in millimetres. Open in OpenSCAD, pick `part`, F6, export STL.

/* [What to render] */
part = "print"; // ["print", "assembled", "plate_a", "plate_b", "stud"]

/* [Main dimensions] */
plate_r     = 13;    // plate radius
plate_t     = 3.5;   // plate thickness
rod_len     = 15;    // clear space between the plates (key stack height)
rod_d       = 5;     // stud diameter - must pass through your key holes

/* [Thread] */
pitch       = 1.25;  // thread pitch
thread_e    = 0.35;  // eccentricity; thread depth = 2 * thread_e
thread_len  = 3;     // depth of the threaded hole in each plate
clearance   = 0.25;  // radial play in the threaded holes; raise if too tight
flat        = 0.5;   // flat on the stud's underside so it sits on the bed

/* [Keyring loop] */
loop_hole_d = 4.5;   // hole for the split ring
loop_wall   = 2.3;   // material around the hole

/* [Quality] */
$fn = 96;

eps = 0.01;
end_len = thread_len - 0.3;   // threaded length at each end of the stud

// A round "eccentric" thread: an off-centre circle extruded with a twist.
// Phase is tied to z = 0 of the calling frame, so parts placed in the same
// frame mate exactly. Prints cleanly and needs no thread library.
module helix(r, z0, z1) {
    translate([0, 0, z0])
        linear_extrude(height = z1 - z0, twist = -360 * (z1 - z0) / pitch,
                       slices = ceil((z1 - z0) / pitch * 48))
            rotate(360 * z0 / pitch) translate([thread_e, 0]) circle(r = r);
}

// Disc with chamfered top and bottom edges.
module disc(r, t, c = 0.6) {
    hull() {
        cylinder(r1 = r - c, r2 = r, h = c);
        translate([0, 0, t - c]) cylinder(r1 = r, r2 = r - c, h = c);
    }
}

// Threaded blind hole and lead-in chamfer. z0..z1 in the plate's frame;
// phase_z is where the stud's z = 0 sits in that frame.
module threaded_hole(z0, z1, mouth_z, mouth_dir, phase_z) {
    translate([0, 0, phase_z])
        helix(rod_d / 2 - thread_e + clearance, z0 - phase_z, z1 - phase_z);
    translate([0, 0, mouth_z])
        mirror([0, 0, mouth_dir < 0 ? 1 : 0])
            translate([0, 0, -0.8 + eps]) cylinder(d1 = rod_d - 0.5, d2 = rod_d + 1, h = 0.8);
}

module stud() {
    difference() {
        union() {
            helix(rod_d / 2 - thread_e, 0, 2 * end_len + rod_len);
            translate([0, 0, end_len]) cylinder(d = rod_d + 0.1, h = rod_len);  // slightly proud of the thread crest to avoid a tangent seam
        }
        // flat underside for printing on its side
        translate([-rod_d - (rod_d / 2 - flat), -rod_d, -1])
            cube([rod_d, 2 * rod_d, 2 * end_len + rod_len + 2]);
    }
}

module plate_a(phase_z = 0) {
    loop_r = loop_hole_d / 2 + loop_wall;
    loop_x = plate_r + loop_hole_d / 2 + 0.8;

    difference() {
        union() {
            disc(plate_r, plate_t);
            // keyring tab, blended into the plate
            hull() {
                translate([plate_r - loop_r - 1, 0, 0]) cylinder(r = loop_r, h = plate_t);
                translate([loop_x, 0, 0])               cylinder(r = loop_r, h = plate_t);
            }
        }
        translate([loop_x, 0, -eps]) cylinder(d = loop_hole_d, h = plate_t + 2 * eps);
        // hole opens upward, toward the keys
        threaded_hole(plate_t - thread_len, plate_t + eps, plate_t, 1, phase_z);
    }
}

// Modelled in its assembled orientation: the threaded hole opens downward.
module plate_b(phase_z = 0) {
    notches = 18;
    difference() {
        disc(plate_r, plate_t);
        threaded_hole(-eps, thread_len, 0, -1, phase_z);
        // grip notches around the rim
        for (i = [0 : notches - 1])
            rotate(i * 360 / notches)
                translate([plate_r + 0.4, 0, -eps]) cylinder(d = 1.6, h = plate_t + 2 * eps, $fn = 16);
    }
}

if (part == "plate_a") plate_a();
else if (part == "plate_b") translate([0, 0, plate_t]) rotate([180, 0, 0]) plate_b();
else if (part == "stud") translate([0, 0, rod_d / 2 - flat]) rotate([0, -90, 0]) stud();
else if (part == "assembled") {
    // stud frame: plate A's top face sits at z = end_len
    color("SteelBlue") translate([0, 0, end_len - plate_t]) plate_a(phase_z = plate_t - end_len);
    color("Silver")    stud();
    color("Orange")    translate([0, 0, end_len + rod_len]) plate_b(phase_z = -(end_len + rod_len));
}
else { // print layout: plates flat with outer faces down, stud on its side
    plate_a();
    translate([-(2 * plate_r + 6), 0, plate_t]) rotate([180, 0, 0]) plate_b();
    translate([-(2 * end_len + rod_len) / 2 - plate_r, plate_r + 6, rod_d / 2 - flat])
        rotate([0, -90, 0]) translate([0, 0, -(2 * end_len + rod_len)]) stud();
}
