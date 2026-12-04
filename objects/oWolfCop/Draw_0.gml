// =====================================================================
//  oWolfCop -> Draw
//  Vision cone, the guard, its alert meter and a health bar when hurt.
// =====================================================================

var _alive = (state != "dead");

// --- Vision cone ------------------------------------------------------
// A faint fan that stops at walls, so the player can read where the guard
// is looking. Amber while suspicious or searching, red while chasing.
if (_alive && state != "stunned") {
    var _cone_col = make_colour_rgb(236, 228, 212);
    var _cone_a   = 0.07;
    if (state == "suspicious" || state == "search") {
        _cone_col = make_colour_rgb(232, 168, 64);
        _cone_a   = 0.10;
    } else if (state == "chase" || state == "attack") {
        _cone_col = make_colour_rgb(214, 58, 58);
        _cone_a   = 0.11;
    }

    var _ex = x;
    var _ey = y - 16;
    var _center = (facing >= 0) ? 0 : 180;
    var _rays = 10;

    draw_set_alpha(_cone_a * image_alpha);
    draw_set_colour(_cone_col);
    draw_primitive_begin(pr_trianglefan);
    draw_vertex(_ex, _ey);
    for (var i = 0; i <= _rays; i++) {
        var _ang = _center - sight_angle + (2 * sight_angle) * i / _rays;
        var _len = sight_range;
        var _tx = _ex + lengthdir_x(_len, _ang);
        var _ty = _ey + lengthdir_y(_len, _ang);

        // Shorten the ray to the first wall (binary search, 5 steps).
        if (collision_line(_ex, _ey, _tx, _ty, oWall, true, true) != noone) {
            var _lo = 0;
            var _hi = _len;
            repeat (5) {
                var _mid = (_lo + _hi) * 0.5;
                if (collision_line(_ex, _ey, _ex + lengthdir_x(_mid, _ang),
                                   _ey + lengthdir_y(_mid, _ang), oWall, true, true) != noone) {
                    _hi = _mid;
                } else {
                    _lo = _mid;
                }
            }
            _len = _lo;
        }
        draw_vertex(_ex + lengthdir_x(_len, _ang), _ey + lengthdir_y(_len, _ang));
    }
    draw_primitive_end();
    draw_set_alpha(1);
}

// --- Radio call ring --------------------------------------------------
if (radio_ring > 0) {
    draw_set_alpha(radio_ring * 0.6);
    draw_set_colour(make_colour_rgb(214, 58, 58));
    var _rr = (1 - radio_ring) * alert_radius * 0.5;
    draw_circle(x, y - 16, _rr, true);
    draw_circle(x, y - 16, _rr + 1, true);
    draw_set_alpha(1);
}

// --- Body -------------------------------------------------------------
// Wind-up: the guard leans back and flashes before the swipe lands.
var _lean = 0;
if (state == "attack" && attack_phase == 0) {
    _lean = -facing * min(6, state_timer * 0.5);
}

draw_sprite_ext(sprite_index, image_index, x + 4 + _lean, y + 6,
                image_xscale, image_yscale, image_angle, c_black,
                0.25 * image_alpha);
draw_sprite_ext(sprite_index, image_index, x + _lean, y,
                image_xscale, image_yscale, image_angle, image_blend, image_alpha);

if (state == "attack" && attack_phase == 0) {
    var _flash = 0.25 + 0.35 * (state_timer / max(1, attack_windup));
    gpu_set_blendmode(bm_add);
    draw_sprite_ext(sprite_index, image_index, x + _lean, y,
                    image_xscale, image_yscale, image_angle, c_orange, _flash);
    gpu_set_blendmode(bm_normal);
}

// --- Debug overlay (F-keys debug builds only) --------------------------
if (debug_mode) {
    draw_set_colour(c_yellow);
    for (var p = 0; p < array_length(patrol_points); p++) {
        var _pt = patrol_points[p];
        draw_circle(_pt.x, _pt.y, (p == patrol_index) ? 12 : 8, true);
    }
    draw_set_colour(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_text(x - 64, y - 96, string_upper(state) + "  S:" + string_format(suspicion, 1, 2)
              + "  M:" + string(memory_timer));
}

// --- Alert indicator --------------------------------------------------
// "?" with a filling meter while suspicious or searching, "!" while chasing.
if (_alive && (alert_level > 0 || state == "suspicious" || state == "search")) {
    var _bob = sin(current_time / 150) * 3;
    var _ax = x;
    var _ay = bbox_top - 26 + _bob;
    var _hot = (state == "chase" || state == "attack");

    if (_hot) {
        var _pulse = 0.5 + 0.5 * sin(current_time / 100);
        draw_set_alpha(0.3 * _pulse);
        draw_set_colour(make_colour_rgb(214, 58, 58));
        draw_circle(_ax, _ay, 24 + _pulse * 8, true);
        draw_set_alpha(1);
    }

    // The same emote bubbles as the dialogue: ? while suspicious, ! when hot.
    var _filter = gpu_get_texfilter();
    gpu_set_texfilter(false);
    draw_sprite_ext(sEmotes, _hot ? 0 : 1, _ax, _ay + 14, 2, 2, 0, c_white, 1);
    gpu_set_texfilter(_filter);

    // Suspicion meter under the "?".
    if (!_hot && suspicion > 0) {
        var _mw = 36;
        var _mx1 = _ax - _mw * 0.5;
        var _my  = _ay + 20;
        draw_set_colour(make_colour_rgb(18, 16, 20));
        draw_rectangle(_mx1 - 1, _my - 1, _mx1 + _mw + 1, _my + 4, false);
        draw_set_colour(make_colour_rgb(232, 168, 64));
        draw_rectangle(_mx1, _my, _mx1 + _mw * suspicion, _my + 3, false);
    }
}

// --- Health bar (when damaged) -----------------------------------------
if (hp < max_hp && _alive) {
    var _bar_w = 48;
    var _bar_h = 5;
    var _bx = x - _bar_w / 2;
    var _by = bbox_top - 8;
    var _pct = hp / max_hp;

    draw_set_colour(make_colour_rgb(18, 16, 20));
    draw_rectangle(_bx - 1, _by - 1, _bx + _bar_w + 1, _by + _bar_h + 1, false);
    draw_set_colour(make_colour_rgb(90, 30, 34));
    draw_rectangle(_bx, _by, _bx + _bar_w, _by + _bar_h, false);
    draw_set_colour(make_colour_rgb(214, 58, 58));
    draw_rectangle(_bx, _by, _bx + _bar_w * _pct, _by + _bar_h, false);
}

draw_set_colour(c_white);
draw_set_alpha(1);
