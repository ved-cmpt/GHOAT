// =====================================================================
//  oPauseMenu -> Draw GUI
// =====================================================================

if (room == rm_menu) exit;

// Don't let the pause UI or FPS counter draw over a conversation.
if (global.dialogue_active) exit;

// The results card has its own full-screen treatment.
if (variable_global_exists("level_complete") && global.level_complete) exit;

// Optional FPS counter while the menu is closed.
if (!is_open) {
    if (global.settings.show_fps) {
        ui_text(12, 8, "FPS " + string(round(fps)), global.font_ui, 2, UI_DUST, fa_left, fa_top, 0.9);
    }
    exit;
}

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();

// --- Dim the frozen level ---------------------------------------------
draw_set_colour(UI_INK);
draw_set_alpha(0.78);
draw_rectangle(0, 0, _gw, _gh, false);
draw_set_alpha(1);
ui_vignette(_gw, _gh, 1);

// --- Panel ------------------------------------------------------------
var _px1 = round((_gw - panel_w) * 0.5);
var _px2 = _px1 + panel_w;
var _py1 = panel_y;
var _py2 = row_rect(row_count - 1).y2 + 76;
ui_panel(_px1, _py1, _px2, _py2, UI_SOOT, 0.97, UI_RED);

// --- Header -----------------------------------------------------------
ui_text(_px1 + 48, _py1 + 30, "PAUSED", global.font_title, 6, UI_BONE, fa_left, fa_top, 1);
ui_text(_px2 - 48, _py1 + 58, instance_exists(oHeist) ? "THE CLOCK IS STOPPED" : "TAKE A BREATHER",
        global.font_ui, 2, UI_DUST, fa_right, fa_middle, 1);
ui_rule(_px1 + 48, _px2 - 48, _py1 + 118, UI_ASH, 1);

// --- Rows -------------------------------------------------------------
for (var i = 0; i < row_count; i++) {
    var _r      = row_rect(i);
    var _is_sel = (i == sel);
    var _cy     = round((_r.y1 + _r.y2) * 0.5);
    var _id     = rows[i];

    var _label    = "";
    var _value    = "";
    var _value_on = false;
    switch (_id) {
        case "resume":     _label = "RESUME";        break;
        case "restart":    _label = "RESTART JOB";   break;
        case "mainmenu":   _label = "MAIN MENU";     break;
        case "volume":     _label = "MASTER";        break;
        case "music":      _label = "MUSIC";         break;
        case "sfx":        _label = "SOUND FX";      break;
        case "fullscreen": _label = "FULLSCREEN";    _value_on = global.settings.fullscreen; _value = _value_on ? "ON" : "OFF"; break;
        case "fps":        _label = "SHOW FPS";      _value_on = global.settings.show_fps;   _value = _value_on ? "ON" : "OFF"; break;
        case "tips":       _label = "TUTORIAL TIPS"; _value_on = global.tips_enabled;        _value = _value_on ? "ON" : "OFF"; break;
    }

    // A thin divider between the actions and the settings.
    if (_id == "volume") ui_rule(_r.x1, _r.x2, _r.y1 - row_gap * 0.5 - 1, UI_ASH, 0.6);
    if (_id == "mainmenu") ui_rule(_r.x1, _r.x2, _r.y1 - row_gap * 0.5 - 1, UI_ASH, 0.6);

    ui_menu_item(_r.x1 + 26, _cy, _label, _is_sel, true, "", 0, 1);

    if (is_slider(_id)) {
        var _vr = slider_rect(i);
        ui_slider(_vr.x1, _vr.x2, _cy, slider_value(_id), _is_sel);
        ui_text(_r.x2, _cy, string(round(slider_value(_id) * 100)) + "%",
                global.font_ui, 2, _is_sel ? UI_BONE : UI_DUST, fa_right, fa_middle, 1);
    } else if (_value != "") {
        ui_text(_r.x2, _cy, _value, global.font_ui, 3, _value_on ? UI_BONE : UI_SMOKE, fa_right, fa_middle, 1);
    } else if (_id == "mainmenu" && instance_exists(oHeist)) {
        // Leaving a heist from here throws the loot away.
        ui_text(_r.x2, _cy, "LOOT IS LOST", global.font_ui, 2, UI_RED, fa_right, fa_middle, 1);
    }
}

// --- Footer -----------------------------------------------------------
input_draw_hints(_gw * 0.5, _py2 - 30,
                 [["nav", "SELECT"], ["confirm", "CHOOSE"], ["pause", "RESUME"]],
                 1, UI_DUST, 0.9);

draw_set_alpha(1);
draw_set_colour(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
