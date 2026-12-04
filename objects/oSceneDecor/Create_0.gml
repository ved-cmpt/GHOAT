// =====================================================================
//  oSceneDecor -> Create
//  Set dressing that makes the farm, barn and bank feel lived in, without
//  touching their collision or room files. oPlayer creates two of these
//  per room: role "back" (behind the characters: props, lighting, dust)
//  and role "front" (in front of them: foreground silhouettes for depth,
//  plus a soft vignette in GUI space).
//  Art: tools/build_farm_assets.py (farm), tools/build_barn_assets.py and
//  tools/build_scene_assets.py (barn props), oBankBackdrop (bank).
// =====================================================================

game_state_init();

role = "back";   // set by oPlayer right after creation

// Floating dust motes, used in the barn and the bank.
motes = [];
for (var i = 0; i < 46; i++) {
    array_push(motes, { x: random(1366), y: random(768), vx: random_range(-0.15, 0.15),
                        vy: random_range(-0.25, -0.05), ph: random(1000) });
}

// Fireflies over the farm at dusk.
fireflies = [];
for (var b = 0; b < 26; b++) {
    array_push(fireflies, { x: random(1920), y: random_range(470, 700), t: random(1000),
                            sp: random_range(0.6, 1.4) });
}

// Chimney smoke puffs from the farmhouse.
smoke = [];
smoke_timer = 0;

// The farm and barn are drawn here now (tools/build_farm_assets.py and
// tools/build_barn_assets.py), so hide the rooms' original background
// layer. The old sprites stay in the project untouched.
if (room == rm_farm || room == rm_barn) {
    var _bg_layer = layer_get_id("Background");
    if (_bg_layer != -1) layer_set_visible(_bg_layer, false);
}

/// @desc Camera position (0, 0 when the room has no view).
cam_x = function() {
    if (view_enabled && view_camera[0] != -1) return camera_get_view_x(view_camera[0]);
    return 0;
};
cam_y = function() {
    if (view_enabled && view_camera[0] != -1) return camera_get_view_y(view_camera[0]);
    return 0;
};

/// @desc Frame 0 or 1 of a farm variant sprite: 1 once the upgrade is bought.
upgrade_frame = function(_id) {
    return upgrade_owned(_id) ? 1 : 0;
};

/// @desc Soft additive light pool.
light_pool = function(_x, _y, _r, _col, _alpha) {
    gpu_set_blendmode(bm_add);
    draw_set_colour(_col);
    for (var k = 0; k < 4; k++) {
        draw_set_alpha(_alpha * (1 - k * 0.22));
        draw_circle(_x, _y, _r * (1 - k * 0.22), false);
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
};

/// @desc Additive light shaft between two horizontal edges.
light_shaft = function(_tx1, _tx2, _ty, _bx1, _bx2, _by, _col, _alpha) {
    gpu_set_blendmode(bm_add);
    draw_set_colour(_col);
    draw_set_alpha(_alpha);
    draw_triangle(_tx1, _ty, _tx2, _ty, _bx2, _by, false);
    draw_triangle(_tx1, _ty, _bx2, _by, _bx1, _by, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
};
