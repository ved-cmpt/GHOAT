// =====================================================================
//  oPauseMenu -> Step
//  ESC / START opens and closes the menu. Up / down (W / S, arrows,
//  d-pad or stick) picks a row, left / right changes a setting, and
//  ENTER / A or a click activates it.
// =====================================================================

// The title screen has its own input handling.
if (room == rm_menu) {
    is_open       = false;
    unpause_timer = 0;
    global.game_paused = false;
    global.dialogue_active = false;
    exit;
}

// A conversation owns the screen and the pause state while it runs.
if (global.dialogue_active) exit;

// The upgrade shop has its own ESC handling; don't stack the two menus.
if (instance_exists(oUpgradeMenu)) {
    var _upgrade_menu = instance_find(oUpgradeMenu, 0);
    if (_upgrade_menu.is_open) exit;
}

// The level-complete card owns the screen. Don't let ESC open the
// pause menu behind it.
if (variable_global_exists("level_complete") && global.level_complete) {
    is_open       = false;
    unpause_timer = 0;
    global.game_paused = false;
    exit;
}

// Only rooms with a playable goat can be paused (not cutscenes).
if (!instance_exists(oPlayer)) {
    if (is_open) {
        is_open = false;
        global.game_paused = false;
    }
    exit;
}

// Delay the unpause by one frame so the closing input is fully consumed.
if (unpause_timer > 0) {
    unpause_timer--;
    if (unpause_timer <= 0) {
        global.game_paused = false;
    }
}

// --- Open / close -----------------------------------------------------
// input_pressed() ignores presses another menu already used this frame,
// so the ESC that closes the shop or skips a conversation can't reopen
// this menu straight away.
if (input_pressed("pause") || (is_open && input_pressed("back"))) {
    input_consume();
    if (is_open) {
        close_menu();
        sfx(snd_ui_close, 1, 0);
    } else {
        open_menu();
        sfx(snd_ui_open, 1, 0);
    }
    exit;
}

if (!is_open) exit;

// --- Mouse ------------------------------------------------------------
var _mx = device_mouse_x_to_gui(0);
var _my = device_mouse_y_to_gui(0);
var _press = mouse_check_button_pressed(mb_left);
var _held  = mouse_check_button(mb_left);
var _moved = (_mx != mx_prev || _my != my_prev);

mx_prev = _mx;
my_prev = _my;

var _hover = -1;
for (var i = 0; i < row_count; i++) {
    var _r = row_rect(i);
    if (point_in_rectangle(_mx, _my, _r.x1, _r.y1, _r.x2, _r.y2)) {
        _hover = i;
        if (_moved || _press) sel = i;
    }
}

// --- Volume sliders ---------------------------------------------------
var _vr = slider_rect(sel);
if (is_slider(rows[sel]) && _press && point_in_rectangle(_mx, _my, _vr.x1, _vr.y1, _vr.x2, _vr.y2)) {
    dragging_vol = true;
}
if (!_held) dragging_vol = false;
if (dragging_vol && is_slider(rows[sel])) {
    set_slider(rows[sel], (_mx - _vr.x1) / (_vr.x2 - _vr.x1));
}

// --- Keyboard / gamepad navigation ------------------------------------
var _sel_before = sel;
if (input_pressed("up")) {
    sel = (sel - 1 + row_count) mod row_count;
}
if (input_pressed("down")) {
    sel = (sel + 1) mod row_count;
}
if (sel != _sel_before) sfx(snd_ui_move, 1, 0);

var _row   = rows[sel];
var _left  = input_pressed("left");
var _right = input_pressed("right");

// Left / right adjusts the selected setting
switch (_row) {
    case "volume":
    case "music":
    case "sfx":
        if (_left)  set_slider(_row, slider_value(_row) - 0.05);
        if (_right) set_slider(_row, slider_value(_row) + 0.05);
        if (_left || _right) sfx(snd_ui_move, 1, 0);
        break;
    case "fullscreen":
        if (_left || _right) {
            global.settings.fullscreen = _right;
            window_set_fullscreen(global.settings.fullscreen);
        }
        break;
    case "fps":
        if (_left || _right) global.settings.show_fps = _right;
        break;
    case "tips":
        if (_left || _right) {
            global.tips_enabled = _right;
            save_game();
        }
        break;
}

// --- Activate ---------------------------------------------------------
var _confirm = input_pressed("confirm");
var _clicked = (_press && _hover != -1);

if ((_confirm || _clicked) && !is_slider(_row)) sfx(snd_ui_confirm, 1, 0);
if (_confirm || _clicked) {
    switch (_row) {
        case "resume":     input_consume(); close_menu(); break;
        case "restart":    input_consume(); restart_level(); break;
        case "fullscreen": toggle_fullscreen(); break;
        case "fps":        global.settings.show_fps = !global.settings.show_fps; break;
        case "tips":       global.tips_enabled = !global.tips_enabled; save_game(); break;
        case "mainmenu":   input_consume(); quit_to_title(); break;
        // "volume" is changed with left / right or the slider.
    }
}
