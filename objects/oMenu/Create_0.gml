// =====================================================================
//  oMenu -> Create
//  The title screen and everything reached from it: the splash, START
//  GAME (Continue / New Game), the story intro, How to Play with animated
//  demos, Settings and the job board. Night Ledger style (scrUI).
//  Nothing here moves on to the farm without a menu choice.
// =====================================================================

// Persistent pause/settings controller shared by every level. It is
// dormant while the title screen is active.
if (!instance_exists(oPauseMenu)) {
    instance_create_depth(0, 0, -10000, oPauseMenu);
}

// When launched from the GameMaker IDE on macOS, the runner window can
// start minimised or off-screen, making it look like the game never
// opened. Restore and center it once the title screen starts. Desktop
// only: the HTML5 runner has no window_restore() (calling it throws a
// ReferenceError that stops the room from starting), and in a browser
// the page, not the game, decides where the canvas sits.
if (!platform_is_browser()) {
    window_restore();
    window_center();
}
window_set_caption("GHOAT: Greatest Heist of All Time");

game_state_init();

if (!variable_global_exists("spawn_x"))          global.spawn_x = -1;
if (!variable_global_exists("spawn_y"))          global.spawn_y = -1;
if (!variable_global_exists("menu_return_room")) global.menu_return_room = rm_barn;
if (!variable_global_exists("menu_return_x"))    global.menu_return_x = 880;
if (!variable_global_exists("menu_return_y"))    global.menu_return_y = 608;
if (!variable_global_exists("title_seen"))       global.title_seen = false;

// The Scout opens this room on the job board. The very first visit shows
// the splash; coming back from a game goes straight to the menu.
if (global.menu_open_board) {
    menu_screen = "levels";
} else {
    menu_screen = global.title_seen ? "title" : "splash";
}
global.menu_open_board = false;

// --- Jobs -------------------------------------------------------------
// Five banks are planned (docs/DEVELOPMENT_ROADMAP.md). A job without a
// room shows as COMING SOON; one beyond global.jobs_unlocked as LOCKED.
levels = [
    { name: "THE FIRST HEIST", short: "FIRST HEIST", place: "FIRST BANK OF BEARINGTON",
      desc: "A sleepy branch with a glass roof. Break in through the skylight, work down the stairs and crack the vault.",
      target_room: Room1, difficulty: 1 },
    { name: "VAULT WING", short: "VAULT WING", place: "BEARINGTON SAVINGS & LOAN",
      desc: "The underground vault. Laser grids switch on and off - time your runs.",
      target_room: noone, difficulty: 2 },
    { name: "THE GETAWAY", short: "GETAWAY", place: "ROOFTOPS AND STORM DRAINS",
      desc: "Grab the payroll and run. A rising alarm chases you across the rooftops.",
      target_room: noone, difficulty: 3 },
    { name: "CITY BANK", short: "CITY BANK", place: "BEARINGTON CITY BANK",
      desc: "Glass, screens and cameras. Every camera feeds one building-wide alarm.",
      target_room: noone, difficulty: 4 },
    { name: "THE LAST SCORE", short: "LAST SCORE", place: "BEARINGTON CENTRAL",
      desc: "Mr. Bearington's own vault. Everything you have learned, all at once.",
      target_room: noone, difficulty: 5 }
];

/// @desc "open", "done", "locked" or "soon" for job _i.
level_state = function(_i) {
    var _lv = levels[_i];
    if (_lv.target_room == noone) return "soon";
    if (_i >= global.jobs_unlocked) return "locked";
    if (_i == 0 && global.heists_completed > 0) return "done";
    return "open";
};

/// @desc Screen position of job node _i: one straight line, evenly spaced
///       across the route panel (x 60 .. 1306).
level_node = function(_i) {
    var _w = (display_get_gui_width() - 120) / array_length(levels);
    return { x: round(60 + _w * (_i + 0.5)), y: 350 };
};

/// @desc Draws a small round check badge (a finished job).
draw_check_badge = function(_x, _y) {
    draw_set_colour(UI_INK);
    draw_circle(_x, _y, 14, false);
    draw_set_colour(UI_MOSS);
    draw_circle(_x, _y, 12, false);
    draw_set_colour(UI_INK);
    draw_line_width(_x - 6, _y, _x - 2, _y + 5, 3);
    draw_line_width(_x - 2, _y + 5, _x + 6, _y - 5, 3);
};

// --- How to Play topics ------------------------------------------------
// Each topic has a looping animated demo (draw_demo) and a short line.
howto_topics = [
    { head: "MOVE",   action: "move",     text: "Walk left and right. The goat speeds up going downstairs." },
    { head: "JUMP",   action: "jump",     text: "Hold for a higher jump. You can still jump just after leaving a ledge." },
    { head: "DASH",   action: "dash",     text: "A flat burst that smashes doors, glass and guards. Short cooldown." },
    { head: "THROW",  action: "throw",    text: "Buy HORN THROW from the Elder. The horn flies out and comes back." },
    { head: "TALK",   action: "interact", text: "Stand next to a character and press the talk button." },
    { head: "LOOT",   action: "",         text: "Grab cash and gold. You only keep it if you escape!" },
    { head: "GUARDS", action: "",         text: "Stay out of the cones. A ? fills while a guard gets suspicious." },
    { head: "ESCAPE", action: "",         text: "Loot the vault, then reach the sewer hatch before time runs out." }
];
demo_t = 0;

// --- Menu lists -------------------------------------------------------
title_items = [
    { label: "START GAME",  action: "start" },
    { label: "STORY",       action: "story" },
    { label: "HOW TO PLAY", action: "howto" },
    { label: "SETTINGS",    action: "settings" }
];
// A browser tab can't be quit from inside the game (game_end() would just
// leave a blank page), so the HTML5 build has no QUIT.
if (!platform_is_browser()) {
    array_push(title_items, { label: "QUIT", action: "quit" });
}

/// @desc START GAME offers Continue only when there is a game to continue.
build_start_items = function() {
    start_items = [];
    if (game_has_progress()) {
        array_push(start_items, { label: "CONTINUE", action: "continue",
                                  tag: ui_money(global.bank_balance) + "  /  "
                                       + string(global.heists_completed) + " JOBS" });
    }
    array_push(start_items, { label: "NEW GAME", action: "new", tag: "" });
    array_push(start_items, { label: "BACK",     action: "back", tag: "" });
};
build_start_items();

// The HTML5 runner ignores window_set_fullscreen(), so a FULLSCREEN row
// would do nothing in a browser.
settings_rows = platform_is_browser()
    ? ["volume", "music", "sfx", "fps", "tips", "back"]
    : ["volume", "music", "sfx", "fullscreen", "fps", "tips", "back"];
confirm_items = ["NO, GO BACK", "YES, START OVER"];

sel          = 0;
sel_anim     = 1;     // 0 -> 1 slide when the selection changes
sel_prev     = -1;
denied_timer = 0;     // shake feedback when a locked job is chosen
denied_index = -1;
denied_text  = "";

// --- Fade transition --------------------------------------------------
fade         = global.title_seen ? 1 : 0;
fade_dir     = global.title_seen ? -1 : 0;
next_screen  = "";
pending_room = noone;

// Last mouse position, so keyboard navigation is not overridden by a
// stationary cursor sitting on top of a button.
mx_prev = -1;
my_prev = -1;
dragging_vol = false;

// --- Atmosphere -------------------------------------------------------
rain = [];
for (var i = 0; i < 90; i++) {
    array_push(rain, { x: random(1500), y: random(768), spd: random_range(9, 15), len: random_range(8, 18) });
}
anim_t = 0;

// --- Layout -----------------------------------------------------------
list_x  = 132;   // menu rows (left column)
list_y0 = 352;
list_dy = 50;


// =====================================================================
//  Helpers
// =====================================================================

/// @desc How many selectable rows the current screen has.
item_count = function() {
    switch (menu_screen) {
        case "title":    return array_length(title_items);
        case "start":    return array_length(start_items);
        case "settings": return array_length(settings_rows);
        case "confirm":  return array_length(confirm_items);
        case "levels":   return array_length(levels);
        case "howto":    return array_length(howto_topics) + 1;  // + BACK
    }
    return 1;
};

/// @desc Mouse hit box for row _i of the current screen.
button_rect = function(_i) {
    switch (menu_screen) {
        case "levels":
            var _n = level_node(_i);
            return { x1: _n.x - 90, y1: _n.y - 60, x2: _n.x + 90, y2: _n.y + 106 };
        case "howto":
            var _hy = 196 + _i * 46;
            return { x1: list_x - 30, y1: _hy - 20, x2: list_x + 300, y2: _hy + 20 };
        case "confirm":
            var _cy = 430 + _i * 50;
            return { x1: 683 - 220, y1: _cy - 22, x2: 683 + 220, y2: _cy + 22 };
        case "settings":
            var _sy = 230 + _i * 52;
            return { x1: list_x - 30, y1: _sy - 22, x2: list_x + 720, y2: _sy + 22 };
    }
    var _y = list_y0 + _i * list_dy;
    return { x1: list_x - 30, y1: _y - 22, x2: list_x + 460, y2: _y + 22 };
};

/// @desc Screen-space track of the slider in settings row _i.
volume_rect = function(_i = 0) {
    var _r = button_rect(_i);
    var _cy = (_r.y1 + _r.y2) * 0.5;
    return { x1: list_x + 360, y1: _cy - 10, x2: list_x + 620, y2: _cy + 10 };
};

/// @desc True for the volume rows, which are sliders.
is_slider_row = function(_id) {
    return (_id == "volume" || _id == "music" || _id == "sfx");
};

/// @desc Fades to black, then switches to _screen or _room.
begin_fade = function(_screen, _room) {
    next_screen  = _screen;
    pending_room = _room;
    fade_dir     = 1;
};

/// @desc Plays the story intro over the menu. _then is "title" or "farm".
start_story = function(_then) {
    input_consume();   // the press that chose STORY shouldn't skip panel one
    var _s = instance_create_depth(0, 0, -100, oStoryIntro);
    _s.then_action = _then;
};

/// @desc Runs the selected row on the title screen.
activate_title = function() {
    switch (title_items[sel].action) {
        case "start":    build_start_items(); begin_fade("start", noone); break;
        case "story":    start_story("title");               break;
        case "howto":    demo_t = 0; begin_fade("howto", noone); break;
        case "settings": begin_fade("settings", noone);      break;
        case "quit":     game_end();                         break;
    }
};

/// @desc Runs the selected row of the START GAME submenu.
activate_start = function() {
    switch (start_items[sel].action) {
        case "continue": begin_fade("farm", noone); break;
        case "new":
            if (game_has_progress()) {
                begin_fade("confirm", noone);
            } else {
                game_new();
                start_story("farm");
            }
            break;
        case "back": begin_fade("title", noone); break;
    }
};

/// @desc Left / right on a settings row. _dir is -1 or 1.
adjust_setting = function(_dir) {
    var _pause = instance_find(oPauseMenu, 0);

    switch (settings_rows[sel]) {
        case "volume":
        case "music":
        case "sfx":
            _pause.set_slider(settings_rows[sel], _pause.slider_value(settings_rows[sel]) + _dir * 0.05);
            break;
        case "fullscreen":
            global.settings.fullscreen = (_dir > 0);
            window_set_fullscreen(global.settings.fullscreen);
            break;
        case "fps":
            global.settings.show_fps = (_dir > 0);
            break;
        case "tips":
            global.tips_enabled = (_dir > 0);
            break;
    }
};

/// @desc Enter or click on a settings row.
toggle_setting = function() {
    switch (settings_rows[sel]) {
        case "fullscreen": adjust_setting(global.settings.fullscreen ? -1 : 1); break;
        case "fps":        adjust_setting(global.settings.show_fps ? -1 : 1);   break;
        case "tips":       adjust_setting(global.tips_enabled ? -1 : 1);        break;
        case "back":       leave_settings(); break;
    }
};

leave_settings = function() {
    dragging_vol = false;

    var _pause = instance_find(oPauseMenu, 0);
    _pause.save_settings();
    save_game();
    begin_fade("title", noone);
};

/// @desc Old helper kept for anything that still calls it.
draw_ui_text = function(_x, _y, _str, _scale, _col, _halign, _alpha) {
    gui_text(_x, _y, _str, _scale, _col, _halign, _alpha);
};


// =====================================================================
//  Drawing helpers
// =====================================================================

/// @desc The night city, searchlights, rain and (optionally) the goat on
///       the rooftop. _dim darkens it for submenus (0..1).
draw_backdrop = function(_show_goat, _dim) {
    var _gw = display_get_gui_width();
    var _gh = display_get_gui_height();
    draw_sprite_stretched(sTitleCity, 0, 0, 0, _gw, _gh);

    // Two searchlights sweep the sky from the bank's roof.
    gpu_set_blendmode(bm_add);
    for (var b = 0; b < 2; b++) {
        var _bx = 1034;
        var _by = 130;
        var _ang = 90 + 28 * sin(anim_t / 160 + b * 2.4) + (b == 0 ? 14 : -14);
        var _len = 900;
        var _half = 3.2;
        draw_set_alpha(0.05);
        draw_set_colour(make_colour_rgb(255, 226, 190));
        draw_triangle(_bx, _by,
                      _bx + lengthdir_x(_len, _ang - _half), _by + lengthdir_y(_len, _ang - _half),
                      _bx + lengthdir_x(_len, _ang + _half), _by + lengthdir_y(_len, _ang + _half), false);
        draw_set_alpha(0.035);
        draw_triangle(_bx, _by,
                      _bx + lengthdir_x(_len, _ang - _half * 0.4), _by + lengthdir_y(_len, _ang - _half * 0.4),
                      _bx + lengthdir_x(_len, _ang + _half * 0.4), _by + lengthdir_y(_len, _ang + _half * 0.4), false);
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);

    // The goat on the rooftop ledge, looking at the bank.
    if (_show_goat) {
        var _frames = sprite_get_number(sGoatIdle);
        var _f = floor(anim_t / 9) mod _frames;
        draw_sprite_ext(sGoatIdle, _f, 812 + 2, 614 + 2, 2, 2, 0, c_black, 0.5);
        draw_sprite_ext(sGoatIdle, _f, 812, 614, 2, 2, 0, c_white, 1);
    }

    // Rain.
    draw_set_colour(make_colour_rgb(170, 160, 180));
    draw_set_alpha(0.22);
    for (var r = 0; r < array_length(rain); r++) {
        var _d = rain[r];
        draw_line(_d.x, _d.y, _d.x - _d.len * 0.3, _d.y + _d.len);
    }
    draw_set_alpha(1);

    if (_dim > 0) {
        draw_set_alpha(_dim);
        draw_set_colour(UI_INK);
        draw_rectangle(0, 0, _gw, _gh, false);
        draw_set_alpha(1);
    }
    ui_vignette(_gw, _gh, 1);
    ui_scanlines(_gw, _gh, 0.06);
};

/// @desc The GHOAT logo with its subtitle, left edge at _x.
draw_logo = function(_x, _y, _scale) {
    ui_text(_x, _y, "GHOAT", global.font_title, _scale, UI_BONE, fa_left, fa_top, 1);
    var _w = ui_width("GHOAT", global.font_title, _scale);
    var _h = ui_line(global.font_title, _scale);
    draw_set_colour(UI_RED);
    draw_rectangle(_x, _y + _h - _scale * 2, _x + _w, _y + _h - _scale, false);
    ui_text(_x, _y + _h + 10, "GREATEST HEIST OF ALL TIME", global.font_ui,
            max(2, round(_scale / 3)), UI_DUST, fa_left, fa_top, 1);
};

/// @desc A screen heading: big condensed title and a red rule.
draw_heading = function(_x, _y, _text, _sub) {
    ui_text(_x, _y, _text, global.font_title, 5, UI_BONE, fa_left, fa_top, 1);
    var _h = ui_line(global.font_title, 5);
    ui_rule(_x, _x + 120, _y + _h + 2, UI_RED, 1);
    if (_sub != "") ui_text(_x, _y + _h + 14, _sub, global.font_ui, 2, UI_DUST, fa_left, fa_top, 1);
};

/// @desc Small padlock icon centred on (_x, _y).
draw_lock = function(_x, _y, _col) {
    draw_set_colour(_col);
    draw_rectangle(_x - 9, _y - 2, _x + 9, _y + 12, false);
    draw_rectangle(_x - 7, _y - 12, _x - 4, _y - 2, false);
    draw_rectangle(_x + 4, _y - 12, _x + 7, _y - 2, false);
    draw_rectangle(_x - 7, _y - 14, _x + 7, _y - 11, false);
    draw_set_colour(UI_INK);
    draw_rectangle(_x - 1, _y + 2, _x + 1, _y + 7, false);
};

/// @desc Draws the looping How to Play demo for topic _i inside the box.
draw_demo = function(_i, _x1, _y1, _x2, _y2, _t) {
    var _floor = _y2 - 52;
    var _cx = (_x1 + _x2) * 0.5;
    var _goat_y = _floor - 60;   // sGoatIdle origin sits 30 px above the feet, x2
    var _head = howto_topics[_i].head;

    // Stage: dark wall and a floor line.
    draw_set_colour(make_colour_rgb(26, 22, 30));
    draw_rectangle(_x1, _y1, _x2, _floor, false);
    draw_set_colour(make_colour_rgb(16, 14, 19));
    draw_rectangle(_x1, _floor, _x2, _y2, false);
    draw_set_colour(UI_ASH);
    draw_rectangle(_x1, _floor, _x2, _floor + 1, false);

    var _f = 0;
    switch (_head) {
        case "MOVE":
            var _p = (_t mod 240) / 240;
            var _dir = (_p < 0.5) ? 1 : -1;
            var _gx = _cx + 180 * sin(_p * 2 * pi);
            _f = floor(_t / 5) mod sprite_get_number(sGoatWalk);
            draw_sprite_ext(sGoatWalk, _f, _gx, _goat_y, 2 * sign(cos(_p * 2 * pi) + 0.0001), 2, 0, c_white, 1);
            break;

        case "JUMP":
            var _jp = (_t mod 90) / 50;
            var _jy = (_jp < 1) ? -sin(_jp * pi) * 120 : 0;
            var _jf = 0;
            if (_jp < 1) _jf = (_jp < 0.35) ? 1 : ((_jp < 0.65) ? 2 : 3);
            draw_sprite_ext((_jp < 1) ? sGoatJump : sGoatIdle, _jf, _cx, _goat_y + _jy, 2, 2, 0, c_white, 1);
            break;

        case "DASH":
            var _dp = _t mod 150;
            var _dx = _x1 + 110;
            var _hit = false;
            if (_dp >= 40 && _dp < 56) _dx = lerp(_x1 + 110, _x2 - 230, (_dp - 40) / 16);
            if (_dp >= 56) {
                _dx = _x2 - 230;
                _hit = true;
            }
            // After-images while dashing.
            if (_dp >= 40 && _dp < 60) {
                for (var a = 1; a <= 3; a++) {
                    draw_sprite_ext(sGoatRun, 2, _dx - a * 34, _goat_y, 2, 2, 0, UI_RED, 0.25 / a);
                }
            }
            draw_sprite_ext(sGoatRun, (_dp >= 40 && _dp < 60) ? 2 : 0, _dx, _goat_y, 2, 2, 0, c_white, 1);
            var _wx = _x2 - 110 + (_hit ? min(30, (_dp - 56) * 3) : 0);
            draw_sprite_ext(sWolfCop, 0, _wx, _floor - 64, 2, 2, _hit ? -12 : 0, _hit ? make_colour_rgb(255, 150, 150) : c_white, 1);
            break;

        case "THROW":
            var _tp = _t mod 120;
            draw_sprite_ext(sGoatThrow, min(4, floor(_tp / 4)) * ((_tp < 20) ? 1 : 0), _x1 + 130, _goat_y, 2, 2, 0, c_white, 1);
            draw_sprite_ext(sDoor, 0, _x2 - 90, _floor - 64, 2, 2, 0, c_white, 1);
            if (_tp >= 12) {
                var _hp = (_tp - 12) / 100;
                var _out = (_hp < 0.5) ? _hp * 2 : (1 - _hp) * 2;
                var _hx = lerp(_x1 + 180, _x2 - 160, _out);
                draw_sprite_ext(Horn, 0, _hx, _floor - 110, 1, 1, _t * 25, c_white, 1);
            }
            break;

        case "TALK":
            draw_sprite_ext(sGoatIdle, floor(_t / 9) mod 4, _cx - 90, _goat_y, 2, 2, 0, c_white, 1);
            draw_sprite_ext(sPlayer, 0, _cx + 90, _floor - 62, 2, 2, 0, make_colour_rgb(215, 220, 255), 1);
            if ((_t mod 160) > 30) {
                var _bw = input_badge_width("interact", 1) + 70;
                ui_panel(_cx + 90 - _bw * 0.5, _floor - 190, _cx + 90 + _bw * 0.5, _floor - 156, UI_INK, 0.9, UI_RED);
                var _bx = input_draw_badge(_cx + 90 - _bw * 0.5 + 10, _floor - 173, "interact", 1, 1);
                ui_text(_cx + 90 - _bw * 0.5 + 18 + _bx, _floor - 173, "TALK", global.font_ui, 2, UI_BONE, fa_left, fa_middle, 1);
            }
            break;

        case "LOOT":
            var _lp = (_t mod 200) / 200;
            var _lx = lerp(_x1 + 80, _x2 - 80, _lp);
            for (var c = 0; c < 5; c++) {
                var _cxp = _x1 + 170 + c * 90;
                if (_lx < _cxp - 10) {
                    var _bob = sin((_t + c * 20) / 10) * 4;
                    draw_sprite_ext((c mod 2 == 0) ? sCash : sGoldBar, 0, _cxp, _floor - 40 + _bob, 1, 1, 0, c_white, 1);
                } else if (_lx < _cxp + 70) {
                    var _rise = (_lx - _cxp) * 0.5;
                    ui_text(_cxp, _floor - 70 - _rise, (c mod 2 == 0) ? "+$50" : "+$250", global.font_ui, 2,
                            UI_RED, fa_center, fa_middle, 1 - (_lx - _cxp) / 70);
                }
            }
            draw_sprite_ext(sGoatRun, floor(_t / 4) mod 6, _lx, _goat_y, 2, 2, 0, c_white, 1);
            break;

        case "GUARDS":
            var _gp = _t mod 300;
            var _sus = clamp((_gp - 100) / 80, 0, 1);
            var _wolf_x = _x2 - 140;
            var _cone = (_sus >= 1) ? UI_RED : ((_sus > 0) ? UI_EMBER : UI_BONE);
            draw_set_alpha(0.12);
            draw_set_colour(_cone);
            draw_triangle(_wolf_x, _floor - 70, _x1 + 120, _floor - 170, _x1 + 120, _floor + 10, false);
            draw_set_alpha(1);
            var _goat_x = lerp(_x1 + 60, _x1 + 260, clamp((_gp - 40) / 60, 0, 1));
            draw_sprite_ext(sGoatIdle, floor(_t / 9) mod 4, _goat_x, _goat_y, 2, 2, 0, c_white, 1);
            draw_sprite_ext(sWolfCop, 0, _wolf_x, _floor - 64, -2, 2, 0, c_white, 1);
            if (_sus > 0) {
                draw_sprite(sAlertIcon, (_sus >= 1) ? 1 : 0, _wolf_x, _floor - 150);
                if (_sus < 1) {
                    draw_set_colour(UI_INK);
                    draw_rectangle(_wolf_x - 19, _floor - 128, _wolf_x + 19, _floor - 123, false);
                    draw_set_colour(UI_EMBER);
                    draw_rectangle(_wolf_x - 18, _floor - 127, _wolf_x - 18 + 36 * _sus, _floor - 124, false);
                }
            }
            break;

        case "ESCAPE":
            var _ep = _t mod 220;
            var _secs = max(0, 9 - floor(_ep / 22));
            ui_text(_cx, _y1 + 40, "0:0" + string(_secs), global.font_title, 5,
                    (_secs <= 3) ? UI_RED : UI_BONE, fa_center, fa_top, 1);
            draw_sprite_ext(sHeistExit, 1, _x2 - 120, _floor - 52, 1, 1, 0, c_white, 1);
            var _ex = lerp(_x1 + 80, _x2 - 120, clamp(_ep / 160, 0, 1));
            if (_ep < 170) {
                draw_sprite_ext(sGoatRun, floor(_t / 4) mod 6, _ex, _goat_y, 2, 2, 0, c_white, 1 - max(0, (_ep - 150) / 20));
            } else {
                ui_text(_x2 - 120, _floor - 130, "CLEAN GETAWAY!", global.font_ui, 2, UI_MOSS, fa_center, fa_middle, 1);
            }
            break;
    }
};
