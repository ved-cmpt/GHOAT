// =====================================================================
//  oWolfCop -> Step
//  Runs the state machine. The behaviour itself is in Create's methods,
//  which are built once instead of every frame.
// =====================================================================

// Freeze with the rest of the game while a menu / conversation is open.
if (game_is_frozen()) exit;

// --- Timers -----------------------------------------------------------
if (state_timer < 1000000) state_timer++;
if (attack_cooldown > 0) attack_cooldown--;
if (stun_timer > 0) stun_timer--;
if (alert_timer > 0) alert_timer--;
if (radio_ring > 0) radio_ring = max(0, radio_ring - 0.03);

// Calm down slowly once nothing is happening.
if (alert_timer <= 0 && alert_level > 0
    && (state == "patrol" || state == "return")) {
    alert_level--;
    alert_timer = 60;
}

// --- Knockback (wall-safe, eased) -------------------------------------
if (kb_speed != 0) {
    move_x(kb_speed);
    kb_speed *= 0.6;
    if (abs(kb_speed) < 0.5) kb_speed = 0;
}

// --- State Machine ----------------------------------------------------
switch (state) {
    case "patrol":     do_patrol();     break;
    case "suspicious": do_suspicious(); break;
    case "chase":      do_chase();      break;
    case "attack":     do_attack();     break;
    case "search":     do_search();     break;
    case "return":     do_return();     break;

    case "stunned":
        if (stun_timer <= 0) {
            // Shaken up, and now certain the goat is about.
            if (instance_exists(oPlayer) && can_see_player()) {
                begin_chase();
            } else {
                begin_search(last_known_x);
            }
        }
        break;

    case "dead":
        // Fade the body out, then remove it so the room stays clean.
        image_alpha = max(image_alpha - 0.02, 0);
        if (state_timer > 40) instance_destroy();
        break;
}

suspicion = clamp(suspicion, 0, 1);

// --- Facing -----------------------------------------------------------
// Never let facing become 0: that used to set image_xscale to 0 and make
// the wolf disappear.
if (facing == 0) facing = 1;
image_xscale = abs(image_xscale) * facing;

// --- Physics ----------------------------------------------------------
// Off a flight, fall and snap to the floor so the wolf never sinks into it.
if (on_stair == noone) {
    if (!place_meeting(x, y + 4, oWall)) {
        y += 4;
    } else {
        while (!place_meeting(x, y + 1, oWall)) y++;
    }
}

// --- Stair contact -----------------------------------------------------
// Guards use the same carpet surface as the goat. After moving, find the
// flight beneath our feet and stand on its steps.
var _was_on_stair = on_stair;
var _stair_hit = stair_surface_at(x, y + 32);

if (_stair_hit != noone) {
    on_stair = _stair_hit.stair;
    y = _stair_hit.y - 32;
} else {
    on_stair = noone;

    if (_was_on_stair != noone) {
        var _landing_y = stair_top_y(_was_on_stair, x);
        if (_landing_y != noone) y = _landing_y - 32;
    }
}
