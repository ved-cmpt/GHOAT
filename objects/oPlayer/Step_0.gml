// Freeze the goat while a menu or a conversation owns the screen. Without
// this the player keeps moving (and can still shoot) behind the overlay.
if (game_is_frozen()) exit;

// Damage invincibility counts down while the game is running.
if (invincible_timer > 0) invincible_timer--;
if (hint_timer > 0) hint_timer--;

// --- Spirit Form ---
if (spirit_timer > 0) spirit_timer--;
if (spirit_cooldown_timer > 0) spirit_cooldown_timer--;
if (input_pressed("spirit") && spirit_cooldown_timer <= 0 && upgrade_owned("spirit")) {
    spirit_timer = spirit_duration;
    spirit_cooldown_timer = spirit_cooldown;
}
image_alpha = (spirit_timer > 0) ? 0.45 : 1;

// Player input: keyboard (A/D or arrows, SPACE/W/UP, SHIFT) or any gamepad
// (left stick or d-pad, A/CROSS, X/SQUARE or RB/R1). See scrInput.
key_left = input_check("left");
key_right = input_check("right");
key_up = input_check("up");
key_down = input_check("down");
key_jump_held = input_check("jump");
key_jump_pressed = input_pressed("jump");
key_jump_released = !key_jump_held && input_released("jump");
key_dash = input_pressed("dash");

// --- Dash Cooldown Management ---
if (dash_cooldown_timer > 0) {
    dash_cooldown_timer--;
}

// --- Trigger Dash ---
if (key_dash && !is_dashing && dash_cooldown_timer <= 0) {
    var _move = key_right - key_left;

    // The dash is a flat left / right burst. It never follows the mouse
    // and never changes height, so mid-air dashes stay predictable.
    if (_move != 0) facing = sign(_move);
    dash_dir = (facing < 0) ? 180 : 0;

    is_dashing = true;
    dash_timer = dash_duration;
    dash_hits = [];
    dash_exit_timer = 0;
    flag_set("tip_dash");

    // Dashing is loud: nearby guards hear it (scrGuardAI).
    guard_noise(x, y, 240);
    sfx(snd_dash);
}

// --- Coyote time + jump buffering ---
var _grounded = place_meeting(x, y + 1, oWall) || (on_stair != noone);
if (_grounded) {
    coyote_timer = coyote_time;
    air_jumps = upgrade_owned("doublejump") ? 1 : 0;
} else if (coyote_timer > 0) {
    coyote_timer--;
}

if (key_jump_pressed) {
    flag_set("tip_jump");
    jump_buffer_timer = jump_buffer_time;
} else if (jump_buffer_timer > 0) {
    jump_buffer_timer--;
}

// --- Movement Logic ---
if (is_dashing) {
    // Flat burst: keep the current height and ignore gravity.
    hsp = lengthdir_x(dashsp, dash_dir);
    vsp = 0;

    dash_timer--;
    if (dash_timer <= 0) {
        is_dashing = false;
        dash_cooldown_timer = dash_cooldown;

        // Carry the horizontal speed for a few frames so the dash eases
        // out instead of stopping dead.
        dash_exit_timer = dash_exit_time;
        dash_exit_hsp   = hsp;
    }
} else {
    // Normal platformer movement. On a stair, downhill movement is faster
    // and uphill movement is heavier, which gives the stairs their
    // Katana ZERO-style momentum.
    var move = key_right - key_left;
    var _speed = walksp;

    if (move != 0) facing = sign(move);

    if (on_stair != noone) {
        var _downhill = (on_stair.dir == 1 && move < 0)
                     || (on_stair.dir == -1 && move > 0);
        _speed = walksp * (_downhill ? 1.65 : 0.85);
    }

    hsp = move * _speed;

    // Dash tail: blend the leftover dash speed back into normal control.
    if (dash_exit_timer > 0) {
        var _tail    = dash_exit_timer / dash_exit_time; // 1 -> 0
        var _control = 1 - _tail;
        hsp = dash_exit_hsp * _tail * _tail + move * _speed * _control;
        dash_exit_timer--;
    }

    if (on_stair != noone) {
        vsp = 0;
    } else {
        vsp = vsp + grv;
        if (vsp > max_fall) vsp = max_fall;
    }

    // Jump (allowed slightly after walking off a ledge, or if pressed just
    // before landing, and from a stair surface)
    if (coyote_timer > 0 && jump_buffer_timer > 0) {
        vsp = -7;
        sfx(snd_jump, 0.9, 0.04);
        coyote_timer = 0;
        jump_buffer_timer = 0;
        on_stair = noone;
    } else if (key_jump_pressed && air_jumps > 0) {
        // Double Jump upgrade
        vsp = -7;
        sfx(snd_double_jump, 0.9, 0.04);
        air_jumps--;
        jump_buffer_timer = 0;
    }

    // Variable jump height: releasing jump early cuts the jump short
    if (key_jump_released && vsp < -3) {
        vsp = -3;
    }
}

// --- Dashing smashes doors open and bowls over guards ---
if (is_dashing) {
    var _door = instance_place(x + sign(hsp), y + sign(vsp), oDoor);
    if (_door != noone) {
        _door.hp -= 2;
        _door.flash = 6;
        sfx((_door.hp <= 0) ? snd_door_break : snd_wood_hit);
        screen_shake((_door.hp <= 0) ? 6 : 2);
        if (_door.hp <= 0) {
            effect_create_depth(-15000, ef_explosion, _door.x, _door.y, 1, c_orange);
            guard_noise(_door.x, _door.y, 480);
            instance_destroy(_door);
        }
    }

    var _wolf = instance_place(x + hsp, y, oWolfCop);
    if (_wolf != noone && variable_instance_exists(_wolf, "take_damage")
        && !array_contains(dash_hits, _wolf)) {
        // A dash overlaps a guard for several frames, but only hits once.
        array_push(dash_hits, _wolf);
        _wolf.take_damage(2, sign(hsp));
    }

    // The bank skylight is a breakable floor. With flat dashes the goat
    // can't dive through it any more, so dashing across the glass smashes
    // it instead.
    var _glass = instance_position(x, y + 34, oSkylight);
    if (_glass != noone) {
        _glass.hp -= 2;
        _glass.flash = 6;
        sfx((_glass.hp <= 0) ? snd_glass_break : snd_glass_hit);
        screen_shake((_glass.hp <= 0) ? 8 : 2);
        if (_glass.hp <= 0) {
            effect_create_depth(-15000, ef_explosion, _glass.x, _glass.y, 1, c_orange);
            guard_noise(_glass.x, _glass.y, 520);
            instance_destroy(_glass);

            // Drop through the new hole instead of gliding over it.
            is_dashing = false;
            dash_exit_timer = 0;
            dash_cooldown_timer = dash_cooldown;
        }
    }

    // The Scout's training scarecrow only yields to a dash. Check the
    // current spot and the next one so a fast dash can't tunnel past it.
    var _scare = instance_place(x + hsp, y, oScarecrow);
    if (_scare == noone) _scare = instance_place(x, y, oScarecrow);
    if (_scare != noone && variable_instance_exists(_scare, "take_damage")
        && !array_contains(dash_hits, _scare)) {
        array_push(dash_hits, _scare);
        _scare.take_damage(1, sign(hsp), true);
    }
}

// =====================================================================
//  SIMPLE PLATFORMER COLLISION (Wall only)
// =====================================================================

// --- Horizontal Collision (Walls) ---
// While following a stair, skip wall collision. The landing slabs share
// the stair endpoints, and the goat's shoulder overlaps their side face
// by a few pixels for one frame when stepping on or off a flight. The
// flights themselves are in open shafts, so there are no real walls to
// catch on while `on_stair` is set.
if (on_stair == noone && place_meeting(x + hsp, y, oWall)) {
    while (!place_meeting(x + sign(hsp), y, oWall)) {
        x = x + sign(hsp);
    }
    hsp = 0;
}
x = x + hsp;

// Falling speed before landing, for the landing thump below.
var _vsp_before = vsp;

// --- Vertical Collision (Walls) ---
if (vsp != 0 && place_meeting(x, y + vsp, oWall)) {
    while (!place_meeting(x, y + sign(vsp), oWall)) {
        y = y + sign(vsp);
    }
    vsp = 0;
}
y = y + vsp;

// --- Stair contact -----------------------------------------------------
// The stair object is visual only. After ordinary wall collision, ask the
// shared helper which flight is under our feet and snap to its carpet.
// Skipping this while jumping upward keeps a jump from re-grabbing a stair.
var _was_on_stair = on_stair;
var _stair_hit = noone;
if (vsp >= -1) {
    _stair_hit = stair_surface_at(x, y + 32);
}

if (_stair_hit != noone) {
    on_stair = _stair_hit.stair;
    y = _stair_hit.y - 32;
    vsp = 0;
    coyote_timer = coyote_time;
    air_jumps = upgrade_owned("doublejump") ? 1 : 0;
} else {
    on_stair = noone;

    // Walking off the top edge should land on the slab, not hang a few
    // pixels below it and get caught by the landing's side face.
    if (_was_on_stair != noone) {
        var _landing_y = stair_top_y(_was_on_stair, x);
        if (_landing_y != noone) y = _landing_y - 32;
    }
}

// --- Dash after-images -------------------------------------------------
if (is_dashing) {
    array_push(trail, { x: x, y: y, f: image_index, s: sprite_index, life: 10 });
}
for (var _ti = array_length(trail) - 1; _ti >= 0; _ti--) {
    trail[_ti].life -= 1;
    if (trail[_ti].life <= 0) array_delete(trail, _ti, 1);
}

// --- Footsteps and landing --------------------------------------------
var _ground_now = (on_stair != noone) || place_meeting(x, y + 1, oWall);
if (_ground_now && !was_grounded && _vsp_before > 6) sfx(snd_land, 0.8);
if (_ground_now && !is_dashing && abs(hsp) > 0.5) {
    step_timer--;
    if (step_timer <= 0) {
        step_timer = 16;
        var _step_snd = snd_step_hard;
        if (room == rm_farm) _step_snd = snd_step_grass;
        if (room == rm_barn) _step_snd = snd_step_wood;
        sfx(_step_snd, 0.5, 0.12);
    }
} else {
    step_timer = 4;
}
was_grounded = _ground_now;

// --- Shooting Logic ---
// Mouse click aims at the cursor. F, RT / R2 aim with the right stick, or
// straight ahead when the stick is centred.
if (input_pressed("throw")) {
    if (upgrade_owned("horn")) {
        throw_horn(false);
    } else {
        show_hint("Buy HORN THROW from the Elder!");
    }
}

// Charge Attack: hold right click (or LT / L2), release at full charge.
if (upgrade_owned("charge")) {
    if (input_released("charge") && charge_timer >= charge_max) {
        throw_horn(true);
    }
    if (input_check("charge")) {
        charge_timer = min(charge_timer + 1, charge_max);
    } else {
        charge_timer = 0;
    }
}

// --- Animation ---------------------------------------------------------
// Throw and hurt are one-shots: they keep control for `anim_lock` frames,
// then hand back to whatever the movement state is doing.
if (anim_lock > 0) {
    anim_lock--;
    if (anim_lock <= 0) anim_state = "";
} else {
    var _on_ground = (on_stair != noone) || place_meeting(x, y + 1, oWall);

    if (!_on_ground) {
        // Launch / apex / fall each have their own painted frame.
        if (anim_state != "jump") animation_set("jump", 0);
        image_speed = 0;
        if (vsp < -3)      image_index = 1;
        else if (vsp < 2)  image_index = 2;
        else               image_index = 3;
    } else if (is_dashing) {
        animation_set("run", 0);
    } else if (abs(hsp) > 0.5) {
        animation_set("walk", 0);
    } else {
        animation_set("idle", 0);
    }
}

// --- Camera ---
// Follow the goat through the tower. The legacy view_xview/view_yview
// variables are read-only in GameMaker Studio 2, so the view has to be
// moved through its camera instead.
if (view_visible[0] && view_camera[0] != -1) {
    var _cam = view_camera[0];
    var _vw  = camera_get_view_width(_cam);
    var _vh  = camera_get_view_height(_cam);

    // Centre the goat horizontally, sit it a little above the middle so
    // there is always more screen below to read the next drop.
    var _tx = clamp(x - _vw * 0.5,  0, room_width  - _vw);
    var _ty = clamp(y - _vh * 0.40, 0, room_height - _vh);

    // Smooth, snappy follow. The clamps keep the camera inside the room.
    cam_x = clamp(lerp(cam_x, _tx, 0.25), 0, room_width  - _vw);
    cam_y = clamp(lerp(cam_y, _ty, 0.25), 0, room_height - _vh);

    // Screen shake (screen_shake() in scrUI), easing out quickly.
    var _sh = variable_global_exists("shake") ? global.shake : 0;
    var _ox = 0;
    var _oy = 0;
    if (_sh > 0.3 && !game_is_frozen()) {
        _ox = irandom_range(-_sh, _sh);
        _oy = irandom_range(-_sh, _sh);
        global.shake = _sh * 0.82;
    } else if (_sh <= 0.3) {
        global.shake = 0;
    }
    camera_set_view_pos(_cam, cam_x + _ox, cam_y + _oy);
}
