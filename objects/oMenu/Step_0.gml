// =====================================================================
//  oMenu -> Step
// =====================================================================

anim_t++;
demo_t++;

// --- Rain -------------------------------------------------------------
for (var r = 0; r < array_length(rain); r++) {
    var _d = rain[r];
    _d.y += _d.spd;
    _d.x -= _d.spd * 0.3;
    if (_d.y > 780) {
        _d.y = random_range(-60, -10);
        _d.x = random(1500);
    }
}

// The story intro owns the screen while it plays.
if (instance_exists(oStoryIntro)) exit;

var _mx = device_mouse_x_to_gui(0);
var _my = device_mouse_y_to_gui(0);

// --- Fade transition --------------------------------------------------
if (fade_dir == 1) {
    fade = min(fade + 0.09, 1);

    if (fade >= 1) {
        if (next_screen == "game" || next_screen == "farm") {
            global.spawn_x = -1;
            global.spawn_y = -1;
            room_goto((next_screen == "farm") ? rm_farm : pending_room);
            exit;
        }
        if (next_screen == "room") {
            room_goto(pending_room);
            exit;
        }

        menu_screen = next_screen;
        sel = 0;
        sel_prev = -1;
        if (menu_screen == "title") global.title_seen = true;
        if (menu_screen == "start") build_start_items();
        if (menu_screen == "levels") {
            // Start on the newest playable job.
            for (var j = array_length(levels) - 1; j >= 0; j--) {
                var _st = level_state(j);
                if (_st == "open" || _st == "done") {
                    sel = j;
                    break;
                }
            }
        }
        fade_dir = -1;
    }
} else if (fade_dir == -1) {
    fade = max(fade - 0.09, 0);
    if (fade <= 0) fade_dir = 0;
}

if (denied_timer > 0) denied_timer--;
if (sel != sel_prev) {
    if (sel_prev != -1 && fade_dir == 0) sfx(snd_ui_move, 1, 0);
    sel_prev = sel;
    sel_anim = 0;
    demo_t = 0;
}
sel_anim = min(1, sel_anim + 0.2);

// No input while the screen is fading
if (fade_dir != 0) exit;

// --- Splash: any key starts -------------------------------------------
if (menu_screen == "splash") {
    if (input_pressed("confirm") || input_pressed("interact") || input_pressed("jump")
        || mouse_check_button_pressed(mb_left)) {
        input_consume();
        sfx(snd_ui_confirm, 1, 0);
        begin_fade("title", noone);
    }
    exit;
}

// --- Selection, shared by every screen --------------------------------
var _count   = item_count();
var _clicked = -1;
var _moved   = (_mx != mx_prev || _my != my_prev);
var _press   = mouse_check_button_pressed(mb_left);
var _held    = mouse_check_button(mb_left);

mx_prev = _mx;
my_prev = _my;

for (var i = 0; i < _count; i++) {
    var _r = button_rect(i);
    if (point_in_rectangle(_mx, _my, _r.x1, _r.y1, _r.x2, _r.y2)) {
        // Only let the mouse take over when it actually moves, so key and
        // pad navigation works with the cursor parked on a row.
        if (_moved || _press) sel = i;
        if (_press) _clicked = i;
    }
}

// The job board is a row of nodes: left / right moves along it.
var _prev_key = (menu_screen == "levels") ? (input_pressed("left") || input_pressed("up"))
                                          : input_pressed("up");
var _next_key = (menu_screen == "levels") ? (input_pressed("right") || input_pressed("down"))
                                          : input_pressed("down");
if (_prev_key) sel = (sel - 1 + _count) mod _count;
if (_next_key) sel = (sel + 1) mod _count;

var _confirm = input_pressed("confirm") || (_clicked != -1);
var _back    = input_pressed("back");
if (_back) sfx(snd_ui_back, 1, 0);
else if (_confirm) sfx(snd_ui_confirm, 1, 0);

// --- Each screen's actions --------------------------------------------
switch (menu_screen) {
    case "title":
        if (_back) {
            begin_fade("splash", noone);
            global.title_seen = false;
        } else if (_confirm) {
            activate_title();
        }
        break;

    case "start":
        if (_back) begin_fade("title", noone);
        else if (_confirm) activate_start();
        break;

    case "howto":
        if (_back || (_confirm && sel == array_length(howto_topics))) {
            begin_fade("title", noone);
        }
        break;

    case "confirm":
        if (_back) {
            begin_fade("start", noone);
        } else if (_confirm) {
            if (sel == 1) {
                game_new();
                start_story("farm");
            } else {
                begin_fade("start", noone);
            }
        }
        break;

    case "settings":
        if (_back) {
            leave_settings();
            break;
        }

        // A volume slider only responds inside its own track.
        var _vr = volume_rect(sel);
        if (is_slider_row(settings_rows[sel]) && _press
            && point_in_rectangle(_mx, _my, _vr.x1, _vr.y1, _vr.x2, _vr.y2)) {
            dragging_vol = true;
        }
        if (!_held) dragging_vol = false;
        if (dragging_vol && is_slider_row(settings_rows[sel])) {
            var _pause = instance_find(oPauseMenu, 0);
            _pause.set_slider(settings_rows[sel], (_mx - _vr.x1) / (_vr.x2 - _vr.x1));
        }

        if (input_pressed("left"))  adjust_setting(-1);
        if (input_pressed("right")) adjust_setting(1);
        if (_confirm && !is_slider_row(settings_rows[sel])) toggle_setting();
        break;

    case "levels":
        if (_back) {
            // Back out to wherever the Scout sent the player from.
            global.spawn_x = global.menu_return_x;
            global.spawn_y = global.menu_return_y;
            begin_fade("room", global.menu_return_room);
            break;
        }
        if (_confirm) {
            var _state = level_state(sel);
            if (_state == "open" || _state == "done") {
                begin_fade("game", levels[sel].target_room);
            } else {
                denied_timer = 24;
                denied_index = sel;
                sfx(snd_ui_error, 1, 0);
                denied_text  = (_state == "soon") ? "THIS BANK IS STILL BEING CASED. COMING SOON."
                                                  : "FINISH THE PREVIOUS JOB FIRST.";
            }
        }
        break;
}
