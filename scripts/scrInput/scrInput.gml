// =====================================================================
//  scrInput
//  One place for every control in the game. Gameplay and menus ask for
//  named actions ("jump", "dash", "confirm"...) instead of raw keys, so
//  the keyboard, the mouse and any Xbox or PlayStation pad all work, and
//  on-screen prompts can show whichever device was used last.
//
//  oInput calls input_update() once per frame in its Begin Step, before
//  any other object reads input.
//
//  Actions
//    left right up down   held directions (menus also use them as presses)
//    jump dash throw      gameplay
//    interact             talk to characters
//    pause                open / close the pause menu
//    confirm back         menus and dialogue
//    tab                  switch shop tabs
//    charge spirit        hidden upgrades (Phase 4)
//    hide_tips            switch tutorial tips off
// =====================================================================

#macro INPUT_STICK_DEADZONE 0.35
#macro INPUT_STICK_MENU     0.55

/// @desc Creates the shared input state. Safe to call more than once.
function input_init() {
    if (variable_global_exists("input")) return;

    global.input = {
        pad:          -1,       // gamepad slot in use, -1 = none
        pad_kind:     "xbox",   // "xbox" or "ps", picks the button names
        device:       "kb",     // last device used: "kb" or "pad"
        consumed:     false,    // true once a menu has eaten this frame's presses
        stick_x:      0,        // left stick as -1 / 0 / 1, this frame
        stick_y:      0,
        stick_prev_x: 0,        // ... and last frame, for menu "presses"
        stick_prev_y: 0,
        mouse_prev_x: 0,
        mouse_prev_y: 0
    };
}

/// @desc Guesses the pad family from its name, so prompts can say
///       CROSS / CIRCLE on a PlayStation pad and A / B on anything else.
function input_detect_kind(_pad) {
    var _desc = string_lower(gamepad_get_description(_pad));
    var _guid = string_lower(gamepad_get_guid(_pad));
    var _sony = ["sony", "playstation", "dualshock", "dualsense", "ps4", "ps5",
                 "wireless controller"];
    for (var i = 0; i < array_length(_sony); i++) {
        if (string_pos(_sony[i], _desc) > 0) return "ps";
    }
    // Sony's USB vendor id (054C) appears little-endian in SDL GUIDs.
    if (string_pos("4c05", _guid) > 0) return "ps";
    return "xbox";
}

/// @desc The gamepad buttons that trigger an action.
function input_pad_buttons(_action) {
    switch (_action) {
        case "left":      return [gp_padl];
        case "right":     return [gp_padr];
        case "up":        return [gp_padu];
        case "down":      return [gp_padd];
        case "jump":      return [gp_face1];
        case "dash":      return [gp_face3, gp_shoulderr];
        case "throw":     return [gp_shoulderrb];
        case "interact":  return [gp_face4];
        case "pause":     return [gp_start];
        case "confirm":   return [gp_face1];
        case "back":      return [gp_face2];
        case "tab":       return [gp_shoulderl];
        case "charge":    return [gp_shoulderlb];
        case "spirit":    return [gp_stickl];
        case "hide_tips": return [gp_select];
    }
    return [];
}

/// @desc Keyboard / mouse state for an action. _mode: 0 held, 1 pressed, 2 released.
function input_kb(_action, _mode) {
    var _keys = [];
    var _mouse = -1;

    switch (_action) {
        case "left":      _keys = [ord("A"), vk_left];  break;
        case "right":     _keys = [ord("D"), vk_right]; break;
        case "up":        _keys = [ord("W"), vk_up];    break;
        case "down":      _keys = [ord("S"), vk_down];  break;
        case "jump":      _keys = [vk_space, ord("W"), vk_up]; break;
        case "dash":      _keys = [vk_shift];           break;
        case "throw":     _keys = [ord("F")]; _mouse = mb_left; break;
        case "interact":  _keys = [ord("E")];           break;
        case "pause":     _keys = [vk_escape];          break;
        case "confirm":   _keys = [vk_enter, vk_space]; break;
        case "back":      _keys = [vk_escape, vk_backspace]; break;
        case "tab":       _keys = [vk_tab];             break;
        case "charge":    _mouse = mb_right;            break;
        case "spirit":    _keys = [ord("Q")];           break;
        case "hide_tips": _keys = [ord("H")];           break;
    }

    for (var i = 0; i < array_length(_keys); i++) {
        var _k = _keys[i];
        if (_mode == 0 && keyboard_check(_k))          return true;
        if (_mode == 1 && keyboard_check_pressed(_k))  return true;
        if (_mode == 2 && keyboard_check_released(_k)) return true;
    }
    if (_mouse != -1) {
        if (_mode == 0 && mouse_check_button(_mouse))          return true;
        if (_mode == 1 && mouse_check_button_pressed(_mouse))  return true;
        if (_mode == 2 && mouse_check_button_released(_mouse)) return true;
    }
    return false;
}

/// @desc Gamepad state for an action. _mode: 0 held, 1 pressed, 2 released.
function input_pad(_action, _mode) {
    var _in = global.input;
    if (_in.pad < 0) return false;

    var _buttons = input_pad_buttons(_action);
    for (var i = 0; i < array_length(_buttons); i++) {
        var _b = _buttons[i];
        if (_mode == 0 && gamepad_button_check(_in.pad, _b))          return true;
        if (_mode == 1 && gamepad_button_check_pressed(_in.pad, _b))  return true;
        if (_mode == 2 && gamepad_button_check_released(_in.pad, _b)) return true;
    }

    // The left stick doubles as the d-pad.
    var _sx = _in.stick_x;
    var _sy = _in.stick_y;
    var _px = _in.stick_prev_x;
    var _py = _in.stick_prev_y;
    var _want_x = 0;
    var _want_y = 0;
    switch (_action) {
        case "left":  _want_x = -1; break;
        case "right": _want_x =  1; break;
        case "up":    _want_y = -1; break;
        case "down":  _want_y =  1; break;
    }
    if (_want_x != 0) {
        if (_mode == 0) return (_sx == _want_x);
        if (_mode == 1) return (_sx == _want_x && _px != _want_x);
        if (_mode == 2) return (_sx != _want_x && _px == _want_x);
    }
    if (_want_y != 0) {
        if (_mode == 0) return (_sy == _want_y);
        if (_mode == 1) return (_sy == _want_y && _py != _want_y);
        if (_mode == 2) return (_sy != _want_y && _py == _want_y);
    }
    return false;
}

/// @desc True while the action is held on any device.
function input_check(_action) {
    input_init();
    return input_kb(_action, 0) || input_pad(_action, 0);
}

/// @desc True on the frame the action is pressed, unless a menu already
///       used this frame's input (see input_consume).
function input_pressed(_action) {
    input_init();
    if (global.input.consumed) return false;
    return input_kb(_action, 1) || input_pad(_action, 1);
}

/// @desc True on the frame the action is released.
function input_released(_action) {
    input_init();
    return input_kb(_action, 2) || input_pad(_action, 2);
}

/// @desc Horizontal movement: -1, 0 or 1.
function input_move_x() {
    return input_check("right") - input_check("left");
}

/// @desc Marks this frame's presses as used. Call it when a key closes a
///       menu, so the same press can't also open another one (for
///       example ESC closing the shop and then opening the pause menu).
function input_consume() {
    input_init();
    global.input.consumed = true;
}

/// @desc True when the last thing the player touched was a gamepad.
function input_using_pad() {
    input_init();
    return (global.input.device == "pad");
}

/// @desc Aim direction from the right stick, or -1 when it is centred.
function input_aim_direction() {
    input_init();
    var _in = global.input;
    if (_in.pad < 0) return -1;
    var _rx = gamepad_axis_value(_in.pad, gp_axisrh);
    var _ry = gamepad_axis_value(_in.pad, gp_axisrv);
    if (point_distance(0, 0, _rx, _ry) < 0.4) return -1;
    return point_direction(0, 0, _rx, _ry);
}

/// @desc Called once per frame by oInput, before anything reads input.
function input_update() {
    input_init();
    var _in = global.input;
    _in.consumed = false;

    // --- Find a pad, and notice when it is unplugged -------------------
    if (_in.pad >= 0 && !gamepad_is_connected(_in.pad)) {
        _in.pad = -1;
        _in.device = "kb";
    }
    if (_in.pad < 0) {
        var _count = gamepad_get_device_count();
        for (var i = 0; i < _count; i++) {
            if (gamepad_is_connected(i)) {
                _in.pad = i;
                _in.pad_kind = input_detect_kind(i);
                gamepad_set_axis_deadzone(i, 0.2);
                break;
            }
        }
    }

    // --- Left stick as digital directions -------------------------------
    _in.stick_prev_x = _in.stick_x;
    _in.stick_prev_y = _in.stick_y;
    _in.stick_x = 0;
    _in.stick_y = 0;
    if (_in.pad >= 0) {
        var _ax = gamepad_axis_value(_in.pad, gp_axislh);
        var _ay = gamepad_axis_value(_in.pad, gp_axislv);
        // Menus need a firmer push than walking, so a resting thumb
        // doesn't scroll through buttons.
        var _held_x = (abs(_in.stick_prev_x) > 0) ? INPUT_STICK_DEADZONE : INPUT_STICK_MENU;
        var _held_y = (abs(_in.stick_prev_y) > 0) ? INPUT_STICK_DEADZONE : INPUT_STICK_MENU;
        if (abs(_ax) > _held_x) _in.stick_x = sign(_ax);
        if (abs(_ay) > _held_y) _in.stick_y = sign(_ay);
    }

    // --- Which device did the player touch last? ------------------------
    var _mx = device_mouse_x_to_gui(0);
    var _my = device_mouse_y_to_gui(0);
    var _mouse_moved = (point_distance(_mx, _my, _in.mouse_prev_x, _in.mouse_prev_y) > 6);
    _in.mouse_prev_x = _mx;
    _in.mouse_prev_y = _my;

    if (keyboard_check_pressed(vk_anykey) || mouse_check_button_pressed(mb_any) || _mouse_moved) {
        _in.device = "kb";
    }
    if (_in.pad >= 0) {
        var _touched = (_in.stick_x != 0 || _in.stick_y != 0)
                    || (input_aim_direction() != -1);
        var _all = [gp_face1, gp_face2, gp_face3, gp_face4, gp_shoulderl, gp_shoulderr,
                    gp_shoulderlb, gp_shoulderrb, gp_select, gp_start, gp_stickl, gp_stickr,
                    gp_padu, gp_padd, gp_padl, gp_padr];
        for (var j = 0; j < array_length(_all) && !_touched; j++) {
            if (gamepad_button_check_pressed(_in.pad, _all[j])) _touched = true;
        }
        if (_touched) _in.device = "pad";
    }
}

// ---------------------------------------------------------------------
//  Prompts
// ---------------------------------------------------------------------

/// @desc Short name of the control for an action on the current device,
///       for use inside sentences ("Press " + input_name("dash")).
function input_name(_action) {
    input_init();
    if (input_using_pad()) {
        var _ps = (global.input.pad_kind == "ps");
        switch (_action) {
            case "jump":      return _ps ? "CROSS" : "A";
            case "confirm":   return _ps ? "CROSS" : "A";
            case "back":      return _ps ? "CIRCLE" : "B";
            case "dash":      return _ps ? "SQUARE" : "X";
            case "interact":  return _ps ? "TRIANGLE" : "Y";
            case "throw":     return _ps ? "R2" : "RT";
            case "pause":     return _ps ? "OPTIONS" : "START";
            case "tab":       return _ps ? "L1" : "LB";
            case "move":      return "LEFT STICK";
            case "aim":       return "RIGHT STICK";
            case "nav":       return "D-PAD";
            case "charge":    return _ps ? "L2" : "LT";
            case "spirit":    return _ps ? "L3" : "LS";
            case "hide_tips": return _ps ? "SHARE" : "VIEW";
        }
        return "?";
    }
    switch (_action) {
        case "jump":      return "SPACE";
        case "confirm":   return "ENTER";
        case "back":      return "ESC";
        case "dash":      return "SHIFT";
        case "interact":  return "E";
        case "throw":     return "CLICK";
        case "pause":     return "ESC";
        case "tab":       return "TAB";
        case "move":      return "A / D";
        case "aim":       return "MOUSE";
        case "nav":       return "W / S";
        case "charge":    return "RIGHT CLICK";
        case "spirit":    return "Q";
        case "hide_tips": return "H";
    }
    return "?";
}

/// @desc Text scale used inside badges of size _scale.
function input_badge_font_scale(_scale) {
    return max(1, round(_scale * 2));
}

/// @desc True if the action is shown as a round pad face button.
function input_is_face_button(_action) {
    if (!input_using_pad()) return false;
    switch (_action) {
        case "jump": case "confirm": case "back": case "dash": case "interact":
            return true;
    }
    return false;
}

/// @desc Draws a button / key badge for an action, left edge at _x and
///       vertically centred on _y. Returns the badge width so text can
///       follow it. Text uses the UI pixel font (scrUI).
function input_draw_badge(_x, _y, _action, _scale, _alpha) {
    input_init();
    ui_init();
    var _label = input_name(_action);
    var _fs = input_badge_font_scale(_scale);
    var _h = 22 * _scale;
    var _r = _h * 0.5;
    var _old_col = draw_get_colour();
    var _old_alpha = draw_get_alpha();
    draw_set_font(global.font_ui);
    draw_set_alpha(_alpha);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);

    // Face buttons are drawn as round buttons in the pad's own style.
    var _face = "";
    if (input_is_face_button(_action)) {
        switch (_action) {
            case "jump": case "confirm": _face = "south"; break;
            case "back":                 _face = "east";  break;
            case "dash":                 _face = "west";  break;
            case "interact":             _face = "north"; break;
        }
    }

    if (_face != "") {
        var _cx = _x + _r;
        var _ps = (global.input.pad_kind == "ps");
        var _fill = make_colour_rgb(46, 42, 48);
        var _mark = c_white;
        if (!_ps) {
            switch (_face) {
                case "south": _fill = make_colour_rgb(84, 160, 70);  break;
                case "east":  _fill = make_colour_rgb(200, 64, 58);  break;
                case "west":  _fill = make_colour_rgb(60, 110, 196); break;
                case "north": _fill = make_colour_rgb(214, 172, 52); break;
            }
        } else {
            switch (_face) {
                case "south": _mark = make_colour_rgb(140, 170, 235); break;
                case "east":  _mark = make_colour_rgb(235, 110, 110); break;
                case "west":  _mark = make_colour_rgb(225, 140, 205); break;
                case "north": _mark = make_colour_rgb(100, 210, 180); break;
            }
        }
        draw_set_colour(UI_INK);
        draw_circle(_cx, _y, _r + 2, false);
        draw_set_colour(_fill);
        draw_circle(_cx, _y, _r, false);

        draw_set_colour(_mark);
        if (!_ps) {
            draw_text_transformed(_cx, _y, _label, _fs, _fs, 0);
        } else {
            var _s = _r * 0.5;
            switch (_face) {
                case "south":
                    draw_line_width(_cx - _s, _y - _s, _cx + _s, _y + _s, 2 * _scale);
                    draw_line_width(_cx - _s, _y + _s, _cx + _s, _y - _s, 2 * _scale);
                    break;
                case "east":
                    draw_circle(_cx, _y, _s, true);
                    draw_circle(_cx, _y, _s - 1, true);
                    break;
                case "west":
                    draw_rectangle(_cx - _s, _y - _s, _cx + _s, _y + _s, true);
                    draw_rectangle(_cx - _s + 1, _y - _s + 1, _cx + _s - 1, _y + _s - 1, true);
                    break;
                case "north":
                    draw_triangle(_cx, _y - _s, _cx - _s, _y + _s * 0.8, _cx + _s, _y + _s * 0.8, true);
                    draw_triangle(_cx, _y - _s + 1, _cx - _s + 1, _y + _s * 0.8 - 1,
                                  _cx + _s - 1, _y + _s * 0.8 - 1, true);
                    break;
            }
        }
        draw_set_colour(_old_col);
        draw_set_alpha(_old_alpha);
        return _h;
    }

    // Everything else is a flat key cap with the key's name on it.
    var _w = input_badge_width(_action, _scale);
    draw_set_colour(UI_INK);
    draw_rectangle(_x - 1, _y - _r - 1, _x + _w + 1, _y + _r + 3, false);
    draw_set_colour(UI_BONE);
    draw_rectangle(_x, _y - _r, _x + _w, _y + _r, false);
    draw_set_colour(UI_DUST);
    draw_rectangle(_x, _y + _r - 2 * _scale, _x + _w, _y + _r, false);
    draw_set_font(global.font_ui);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_colour(UI_INK);
    draw_text_transformed(_x + _w * 0.5, _y, _label, _fs, _fs, 0);

    draw_set_colour(_old_col);
    draw_set_alpha(_old_alpha);
    return _w;
}

/// @desc Width input_draw_badge() would use, without drawing.
function input_badge_width(_action, _scale) {
    ui_init();
    var _h = 22 * _scale;
    if (input_is_face_button(_action)) return _h;
    draw_set_font(global.font_ui);
    return max(_h, string_width(input_name(_action)) * input_badge_font_scale(_scale) + 12 * _scale);
}

/// @desc Draws a row of "[badge] label" prompts centred on _cx.
///       _pairs is an array of [action, label] arrays.
function input_draw_hints(_cx, _y, _pairs, _scale, _col, _alpha) {
    ui_init();
    var _fs = input_badge_font_scale(_scale);
    var _gap = 8 * _scale;
    var _space = 30 * _scale;
    var _total = 0;
    for (var i = 0; i < array_length(_pairs); i++) {
        var _pair = _pairs[i];
        _total += input_badge_width(_pair[0], _scale) + _gap + ui_width(_pair[1], global.font_ui, _fs);
        if (i < array_length(_pairs) - 1) _total += _space;
    }

    var _x = round(_cx - _total * 0.5);
    for (var k = 0; k < array_length(_pairs); k++) {
        var _p = _pairs[k];
        _x += input_draw_badge(_x, _y, _p[0], _scale, _alpha) + _gap;
        ui_text(_x, _y, _p[1], global.font_ui, _fs, _col, fa_left, fa_middle, _alpha);
        _x += ui_width(_p[1], global.font_ui, _fs) + _space;
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
