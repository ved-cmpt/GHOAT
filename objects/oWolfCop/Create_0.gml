// =====================================================================
//  oWolfCop -> Create
//  Bank guard wolf. All behaviour lives in methods defined here once; the
//  Step event only runs the state machine (see scrGuardAI for noise and
//  radio alerts shared between guards).
//
//  States
//    patrol      walking the route from the Room Editor creation code
//    suspicious  glimpsed or heard something: stops, turns, edges closer
//                while the "?" meter fills. Full meter -> chase
//    chase       knows where the goat is. Keeps tracking it for
//                `memory_time` frames after losing sight
//    attack      wind-up (telegraphed), strike, recover
//    search      walks to the last known position and looks around
//    return      walks back to its route, then patrols again
//    stunned     knocked back by a dash or horn
//    dead        fades out
// =====================================================================

// These globals may not exist yet if the wolf is placed in a room that is
// launched directly from the Room Editor (no oPlayer yet).
game_state_init();

// --- Stats (base values; apply_difficulty() scales them) -----------------
max_hp        = 3;
hp            = max_hp;
patrol_speed  = 1.5;
search_speed  = 2.2;
chase_speed   = 4.5;

// --- Senses -----------------------------------------------------------
sight_range   = 280;      // pixels
sight_angle   = 70;       // half-angle of the vision cone (degrees)
los_check     = true;     // walls block sight
notice_rate   = 1 / 45;   // suspicion gained per frame at point-blank range
suspicion     = 0;        // 0..1, full = chase
memory_time   = 150;      // frames a chasing guard keeps tracking unseen
memory_timer  = 0;
search_time   = 240;      // frames spent looking around a last known spot
search_radius = 140;
alert_radius  = 360;      // how far a radio call reaches

// --- State Machine ----------------------------------------------------
state         = "patrol";
state_timer   = 0;

// --- Patrol -----------------------------------------------------------
patrol_points = [];       // set in the Room Editor creation code
patrol_index  = 0;
patrol_wait   = 60;       // frames to wait at each point
patrol_dir    = 1;        // 1 = forward, -1 = reverse

// --- Stair traversal ---------------------------------------------------
// oStair only draws the flight. scrStairSurface lets guards stand and walk
// on the sloped surface.
on_stair = noone;

// --- Chase / search ---------------------------------------------------
chase_target  = noone;
last_known_x  = x;
last_known_y  = y;
search_x      = x;        // current point being checked while searching
alerted       = false;    // true when sent by a radio call (moves faster)
home_x        = x;        // where to go back to after a search
home_y        = y;
look_timer    = 0;        // turns around while searching

// --- Combat -----------------------------------------------------------
attack_range        = 48;
attack_cooldown     = 0;
attack_cooldown_max = 60;
attack_windup       = 18;  // frames of warning before the swipe lands
attack_recover      = 20;
attack_phase        = 0;   // 0 wind-up, 1 recover
damage              = 1;

// --- Knockback --------------------------------------------------------
knockback_force = 8;
kb_speed        = 0;      // horizontal knockback velocity, eases to 0

// --- Stun -------------------------------------------------------------
stun_timer    = 0;
stun_max      = 90;

// --- Visuals ----------------------------------------------------------
image_speed   = 0.2;
facing        = 1;        // 1 = right, -1 = left
alert_level   = 0;        // 0 calm, 1 suspicious "?", 2 alerted "!"
alert_timer   = 0;
radio_ring    = 0;        // expanding ring when calling for backup

// --- Init -------------------------------------------------------------
// Default route: two points left and right of the spawn, kept short so
// the guard does not walk straight into a room wall. Creation code runs
// after this event and replaces it.
patrol_points[0] = { x: x - 96, y: y };
patrol_points[1] = { x: x + 96, y: y };


// =====================================================================
//  Difficulty
// =====================================================================

/// @desc Scales the senses and speed. _level 0 is the first visit to a
///       bank; each successful job (and harder banks) raises it.
apply_difficulty = function(_level) {
    var _l = clamp(_level, 0, 5);
    sight_range   = 280 + 30 * _l;
    chase_speed   = 4.5 + 0.2 * _l;
    search_speed  = 2.2 + 0.15 * _l;
    notice_rate   = (1 / 45) * (1 + 0.25 * _l);
    memory_time   = 150 + 40 * _l;
    search_time   = 240 + 60 * _l;
    search_radius = 140 + 20 * _l;
    alert_radius  = 360 + 60 * _l;
    attack_windup = max(10, 18 - 2 * _l);
};


// =====================================================================
//  Senses
// =====================================================================

/// @desc True if the goat is inside the vision cone with clear line of sight.
can_see_player = function() {
    if (!instance_exists(oPlayer)) return false;

    var _p = instance_find(oPlayer, 0);

    // Spirit Form hides the goat completely.
    if (_p.spirit_timer > 0) return false;

    var _dist = point_distance(x, y, _p.x, _p.y);
    if (_dist > sight_range) return false;

    // The sprite is never rotated, so the look direction comes from `facing`.
    var _look_dir = (facing >= 0) ? 0 : 180;
    var _diff = angle_difference(point_direction(x, y, _p.x, _p.y), _look_dir);

    // Very close guards notice the goat even just behind them.
    if (abs(_diff) > sight_angle && _dist > 56) return false;

    if (los_check) {
        if (collision_line(x, y - 16, _p.x, _p.y - 16, oWall, true, true) != noone) return false;
    }
    return true;
};

/// @desc How fast suspicion grows this frame: faster when the goat is
///       close, much faster once the guard is already on edge.
notice_amount = function() {
    var _p = instance_find(oPlayer, 0);
    var _dist = point_distance(x, y, _p.x, _p.y);
    var _closeness = 1 - clamp(_dist / max(1, sight_range), 0, 1);  // 1 near, 0 far
    var _rate = notice_rate * (0.35 + 1.65 * _closeness);
    if (alerted || state == "search") _rate *= 3;
    return _rate;
};

/// @desc Remember where the goat was just seen.
remember_player = function() {
    var _p = instance_find(oPlayer, 0);
    chase_target = _p;
    last_known_x = _p.x;
    last_known_y = _p.y;
};


// =====================================================================
//  Reactions (called by scrGuardAI and by attacks)
// =====================================================================

/// @desc Something made a noise at (_x, _y). Calm guards come to look.
hear_noise = function(_x, _y, _strength) {
    if (state == "dead" || state == "stunned" || state == "chase" || state == "attack") return;

    last_known_x = _x;
    last_known_y = _y;
    suspicion = max(suspicion, clamp(_strength, 0, 0.9));
    facing = (_x >= x) ? 1 : -1;

    if (state == "search") {
        search_x = _x;      // already looking: check the new spot instead
        state_timer = 0;
    } else {
        set_state("suspicious");
    }
};

/// @desc Another guard radioed in the goat's position.
hear_alert = function(_x, _y) {
    if (state == "dead" || state == "stunned" || state == "chase" || state == "attack") return;

    last_known_x = _x;
    last_known_y = _y;
    alerted = true;
    suspicion = max(suspicion, 0.6);
    alert_level = 2;
    alert_timer = 120;
    begin_search(_x);
};

/// @desc Start chasing: remember the goat, and call nearby guards.
begin_chase = function() {
    remember_player();
    suspicion    = 1;
    memory_timer = memory_time;
    alert_level  = 2;
    alert_timer  = 120;

    if (state != "chase" && state != "attack") {
        set_state("chase");
        radio_ring = 1;
        sfx(snd_alert, 0.9, 0.03);
        sfx(snd_radio, 0.6);
        guard_radio_alert(id, last_known_x, last_known_y, alert_radius);
    }
};

/// @desc Go and look around a spot.
begin_search = function(_x) {
    search_x = _x;
    look_timer = 0;
    set_state("search");
};


// =====================================================================
//  Movement
// =====================================================================

/// @desc Moves horizontally without ever entering a wall. Steps up small
///       ledges (8 px). Returns false if a wall stopped the guard.
move_x = function(_dx) {
    if (_dx == 0) return true;

    // On a stair the flight's own surface is followed; walls along the
    // shaft are open, as in the player's movement.
    if (on_stair != noone) {
        x += _dx;
        return true;
    }

    if (!place_meeting(x + _dx, y, oWall)) {
        x += _dx;
        return true;
    }

    // Small step: hop up onto it if there is head room.
    if (!place_meeting(x + _dx, y - 8, oWall) && place_meeting(x, y + 1, oWall)) {
        y -= 8;
        x += _dx;
        return true;
    }

    // Slide up to the wall, then stop.
    var _s = sign(_dx);
    var _n = 0;
    while (_n < abs(_dx) && !place_meeting(x + _s, y, oWall)) {
        x += _s;
        _n++;
    }
    return false;
};

/// @desc Walk toward an x position. Returns true once there.
walk_to = function(_tx, _speed) {
    var _dx = _tx - x;
    if (abs(_dx) <= max(4, _speed)) return true;
    facing = sign(_dx);
    if (!move_x(_speed * sign(_dx))) return true;  // blocked counts as "there"
    return false;
};

/// @desc True if the goat is on a different floor that walking along x
///       will not reach (it is far above or below and we are not on a
///       flight heading there).
target_unreachable = function(_tx, _ty) {
    return (abs(_ty - y) > 120) && (on_stair == noone) && (abs(_tx - x) < 40);
};


// =====================================================================
//  States
// =====================================================================

/// @desc Switch to a new state and reset its timer.
set_state = function(_new_state) {
    state = _new_state;
    state_timer = 0;

    switch (_new_state) {
        case "patrol":     image_speed = 0.15; alerted = false; break;
        case "suspicious": image_speed = 0;    break;
        case "chase":      image_speed = 0.25; break;
        case "search":     image_speed = 0.2;  break;
        case "return":     image_speed = 0.15; break;
        case "attack":
            image_speed  = 0;
            attack_phase = 0;
            break;
        case "stunned":
            image_speed = 0;
            stun_timer  = stun_max;
            break;
        case "dead":
            image_speed = 0;
            break;
    }
};

/// @desc Walk the route from the Room Editor.
do_patrol = function() {
    var _count = array_length(patrol_points);
    if (_count == 0) return;
    patrol_index = clamp(patrol_index, 0, _count - 1);

    var _target = patrol_points[patrol_index];
    if (abs(_target.x - x) < 8) {
        // Wait at the point, then head for the next one.
        if (state_timer > patrol_wait) {
            var _next = patrol_index + patrol_dir;
            if (_next >= _count || _next < 0) {
                patrol_dir = -patrol_dir;
                _next = patrol_index + patrol_dir;
            }
            patrol_index = clamp(_next, 0, _count - 1);
            state_timer = 0;
        }
    } else {
        facing = sign(_target.x - x);
        if (!move_x(patrol_speed * facing)) {
            // Hit a wall: turn the route around.
            patrol_dir = -patrol_dir;
            patrol_index = clamp(patrol_index + patrol_dir, 0, _count - 1);
            state_timer = 0;
        }
    }

    home_x = x;
    home_y = y;

    if (can_see_player()) {
        remember_player();
        suspicion += notice_amount();
        set_state("suspicious");
    }
};

/// @desc Glimpsed or heard something. Freeze, turn, then edge closer
///       while the meter fills (seen) or drains (not seen).
do_suspicious = function() {
    alert_level = 1;
    alert_timer = 60;

    if (can_see_player()) {
        remember_player();
        suspicion += notice_amount();
        facing = sign(last_known_x - x);
        if (facing == 0) facing = 1;
    } else {
        suspicion -= 1 / 240;
    }

    if (suspicion >= 1) {
        begin_chase();
        return;
    }

    // A short "huh?" pause, then creep toward the spot.
    if (state_timer > 30) {
        walk_to(last_known_x, patrol_speed);
    }

    if (suspicion <= 0) {
        suspicion = 0;
        // Didn't find anything definite: check the spot, then go back.
        if (point_distance(x, 0, last_known_x, 0) > 32) begin_search(last_known_x);
        else set_state("return");
    }
};

/// @desc Run the goat down. While it is out of sight, keep tracking it for
///       a while (the guard can still hear the hooves), then search.
do_chase = function() {
    alert_level = 2;
    alert_timer = 60;

    var _sees = can_see_player();
    if (_sees) {
        remember_player();
        memory_timer = memory_time;
    } else {
        memory_timer--;
        // Still "hearing" the goat: keep following its real position.
        if (memory_timer > 0 && instance_exists(chase_target)) {
            last_known_x = chase_target.x;
            last_known_y = chase_target.y;
        }
    }

    if (memory_timer <= 0 || !instance_exists(chase_target)) {
        begin_search(last_known_x);
        return;
    }

    // Different floor and nowhere to go along x: give up the chase and
    // search where we are.
    if (target_unreachable(last_known_x, last_known_y)) {
        begin_search(last_known_x);
        return;
    }

    var _dx = last_known_x - x;
    if (abs(_dx) >= 8) {
        facing = sign(_dx);
        move_x(chase_speed * facing);
    } else if (on_stair != noone) {
        // Directly above or below on the same flight: advance along the
        // slope, since a horizontal-only step would be zero here.
        var _up = sign(y - last_known_y);
        var _nx = x + on_stair.dir * _up * chase_speed;
        var _high_x = on_stair.x + on_stair.dir * on_stair.w;
        if (_nx >= min(on_stair.x, _high_x) && _nx <= max(on_stair.x, _high_x)) {
            x = _nx;
        }
    }

    // Close enough to swing?
    if (_sees && attack_cooldown <= 0
        && point_distance(x, y, chase_target.x, chase_target.y) < attack_range) {
        set_state("attack");
    }
};

/// @desc Telegraphed swipe: a visible wind-up, the hit, then a recovery.
do_attack = function() {
    if (!instance_exists(chase_target)) {
        set_state("search");
        return;
    }
    facing = sign(chase_target.x - x);
    if (facing == 0) facing = 1;

    if (attack_phase == 0) {
        if (state_timer >= attack_windup) {
            // The swipe lands only if the goat is still in reach.
            var _dist = point_distance(x, y, chase_target.x, chase_target.y);
            if (_dist <= attack_range + 8 && variable_instance_exists(chase_target, "take_damage")) {
                chase_target.take_damage(damage, sign(chase_target.x - x));
            }
            image_blend = c_orange;
            alarm[1] = 8;
            attack_phase = 1;
            state_timer = 0;
            attack_cooldown = attack_cooldown_max;
        }
    } else if (state_timer >= attack_recover) {
        set_state("chase");
    }
};

/// @desc Walk to the last known spot, then look around it for a while.
do_search = function() {
    alert_level = 1;
    alert_timer = 60;

    if (can_see_player()) {
        remember_player();
        suspicion += notice_amount();
        if (suspicion >= 1) {
            begin_chase();
            return;
        }
    } else {
        suspicion = max(0, suspicion - 1 / 600);
    }

    var _spd = alerted ? chase_speed * 0.8 : search_speed;
    if (walk_to(search_x, _spd)) {
        // At the spot: turn around now and then, and check either side.
        look_timer++;
        if (look_timer mod 50 == 0) {
            facing = -facing;
            if (irandom(2) == 0) {
                search_x = clamp(last_known_x + irandom_range(-search_radius, search_radius),
                                 x - search_radius, x + search_radius);
            }
        }
    }

    if (state_timer > search_time) {
        alerted = false;
        set_state("return");
    }
};

/// @desc Head back to where the patrol was interrupted.
do_return = function() {
    if (suspicion > 0) suspicion = max(0, suspicion - 1 / 300);

    if (can_see_player()) {
        remember_player();
        suspicion += notice_amount();
        set_state("suspicious");
        return;
    }

    if (walk_to(home_x, patrol_speed * 1.2) || state_timer > 600) {
        // Pick the nearest route point and carry on.
        var _count = array_length(patrol_points);
        if (_count > 0) {
            var _best = 0;
            var _best_d = abs(patrol_points[0].x - x);
            for (var i = 1; i < _count; i++) {
                var _d = abs(patrol_points[i].x - x);
                if (_d < _best_d) {
                    _best_d = _d;
                    _best = i;
                }
            }
            patrol_index = _best;
        }
        set_state("patrol");
    }
};


// =====================================================================
//  Damage
// =====================================================================

/// @desc Hit by a dash or a horn. Knockback is eased over a few frames
///       and never pushes the guard into a wall.
take_damage = function(_amt, _knockback_dir) {
    if (state == "dead") return;

    hp -= _amt;
    kb_speed = _knockback_dir * knockback_force;
    sfx(snd_punch);

    if (hp <= 0) {
        set_state("dead");
        sfx(snd_thud, 0.9);
        screen_shake(4);
    } else {
        set_state("stunned");
        // Getting hit tells the guard exactly where the goat is.
        if (instance_exists(oPlayer)) remember_player();
    }

    image_blend = c_red;
    alarm[0] = 5;
};

/// @desc Old name kept for anything that still calls it.
return_to_patrol = function() {
    set_state("return");
};
