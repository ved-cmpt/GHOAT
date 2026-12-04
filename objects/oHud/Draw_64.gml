// =====================================================================
//  oHud -> Draw GUI
//  Corner-anchored HUD in the Night Ledger style: hearts top left, money
//  top right (the bank balance is always vault red), the heist clock top
//  centre, tutorial tips along the bottom. Drawn in GUI space, so camera
//  movement doesn't affect it.
// =====================================================================

if (global.dialogue_active || global.level_complete) exit;
if (!instance_exists(oPlayer)) exit;

// The upgrade shop shows the balance itself.
if (instance_exists(oUpgradeMenu)) {
    var _shop = instance_find(oUpgradeMenu, 0);
    if (_shop.is_open) exit;
}

var _p  = instance_find(oPlayer, 0);
var _gw = display_get_gui_width();
var _gh = display_get_gui_height();

// --- Hurt flash: the screen edges go red for a moment --------------------
if (_p.invincible_timer > 40) {
    var _hf = (_p.invincible_timer - 40) / 20;
    draw_set_alpha(0.35 * _hf);
    draw_set_colour(UI_RED);
    for (var e = 0; e < 4; e++) {
        var _m = 6 + e * 10;
        draw_set_alpha(0.3 * _hf * (1 - e / 4));
        draw_rectangle(0, 0, _gw, _m, false);
        draw_rectangle(0, _gh - _m, _gw, _gh, false);
        draw_rectangle(0, 0, _m, _gh, false);
        draw_rectangle(_gw - _m, 0, _gw, _gh, false);
    }
    draw_set_alpha(1);
}

// --- Hearts (top left, below the optional FPS counter) ----------------
for (var i = 0; i < _p.max_hp; i++) {
    // A hurt heart shakes for a moment.
    var _shake = (i == _p.hp && _p.invincible_timer > 40) ? irandom_range(-2, 2) : 0;
    ui_heart(28 + i * 40 + _shake, 34, i < _p.hp);
}

// --- Money and timer --------------------------------------------------
if (instance_exists(oHeist)) {
    var _heist = instance_find(oHeist, 0);

    // Money, top right, on its own plate so it stays crisp on any background.
    var _loot_str = ui_money(_heist.loot);
    var _bank_str = "BANK " + ui_money(global.bank_balance);
    var _pw = max(ui_width(_loot_str, global.font_ui, 4), ui_width(_bank_str, global.font_ui, 2)) + 36;
    ui_plate(_gw - 18 - _pw, 16, _gw - 18, 120, 0.72);
    ui_text_plain(_gw - 36, 26, "LOOT", global.font_ui, 2, UI_BONE, fa_right, fa_top, 1);
    ui_text_plain(_gw - 36, 48, _loot_str, global.font_ui, 4, UI_BONE, fa_right, fa_top, 1);
    ui_text_plain(_gw - 36, 94, _bank_str, global.font_ui, 2, UI_RED, fa_right, fa_top, 1);

    // The clock turns ember in the last minute, then red and pulsing in
    // the last 30 seconds.
    var _left = _heist.time_left;
    var _col = UI_BONE;
    var _alpha = 1;
    if (_left <= 60 * 60) _col = UI_EMBER;
    if (_left <= 30 * 60) {
        _col = UI_RED;
        _alpha = 0.7 + 0.3 * sin(current_time / 120);
    }
    ui_text(_gw * 0.5, 18, frames_to_clock(_left), global.font_title, 5, _col, fa_center, fa_top, _alpha);

    var _obj = _heist.get_objective(_p);
    ui_text(_gw * 0.5, 100, _obj, global.font_ui, 2, UI_BONE, fa_center, fa_middle, 0.9);

    // Alert warning, if any guard is currently chasing the goat.
    var _chased = false;
    var _guard_count = instance_number(oWolfCop);
    for (var _g = 0; _g < _guard_count; _g++) {
        var _guard = instance_find(oWolfCop, _g);
        if (!instance_exists(_guard)) continue;
        if (_guard.state == "chase" || _guard.state == "attack") {
            _chased = true;
            break;
        }
    }
    if (_chased) {
        var _sa = 0.7 + 0.3 * sin(current_time / 100);
        var _sw = ui_width("SPOTTED", global.font_ui, 3) * 0.5 + 16;
        draw_set_alpha(_sa);
        draw_set_colour(UI_RED);
        draw_rectangle(_gw * 0.5 - _sw, 116, _gw * 0.5 + _sw, 142, false);
        draw_set_alpha(1);
        ui_text(_gw * 0.5, 129, "SPOTTED", global.font_ui, 3, UI_BONE, fa_center, fa_middle, 1);
    }
} else {
    // Bank balance, top right, on its own plate so it stays crisp against
    // the farm's bright sky. No drop shadow: at 4x it doubled the outline.
    var _bank_str = ui_money(global.bank_balance);
    var _pw = ui_width(_bank_str, global.font_ui, 4) + 36;
    ui_plate(_gw - 18 - _pw, 16, _gw - 18, 96, 0.72);
    ui_text_plain(_gw - 36, 26, "BANK", global.font_ui, 2, UI_BONE, fa_right, fa_top, 1);
    ui_text_plain(_gw - 36, 48, _bank_str, global.font_ui, 4, UI_RED, fa_right, fa_top, 1);
}

// --- Tutorial tip (bottom of the screen, out of the way) ---------------
if (tip_text != "") {
    var _hide_w = input_badge_width("hide_tips", 1) + 8 + ui_width("HIDE TIPS", global.font_ui, 2);
    var _tw = ui_width(tip_text, global.font_ui, 2);
    var _box_w = _tw + _hide_w + 80;
    var _x1 = round(_gw * 0.5 - _box_w * 0.5);
    var _x2 = _x1 + _box_w;
    ui_panel(_x1, _gh - 64, _x2, _gh - 18, UI_INK, 0.86, UI_RED);
    ui_text(_x1 + 24, _gh - 41, tip_text, global.font_ui, 2, UI_BONE, fa_left, fa_middle, 1);
    input_draw_hints(_x2 - 16 - _hide_w * 0.5, _gh - 41, [["hide_tips", "HIDE TIPS"]], 1, UI_DUST, 0.8);
}

// --- Short hints from the goat ("Buy HORN THROW from the Elder!") -------
// Drawn here in screen space rather than over the goat's head, so they
// never cover the characters' name plates.
if (_p.hint_timer > 0 && _p.hint_text != "") {
    var _ha = min(_p.hint_timer / 20, 1);
    var _hy = instance_exists(oHeist) ? 172 : 110;
    var _hw = ui_width(_p.hint_text, global.font_ui, 2) * 0.5 + 24;

    ui_panel(_gw * 0.5 - _hw, _hy - 18, _gw * 0.5 + _hw, _hy + 18, UI_INK, 0.86 * _ha, UI_RED);
    ui_text(_gw * 0.5, _hy, _p.hint_text, global.font_ui, 2, UI_BONE, fa_center, fa_middle, _ha);
}

// --- Fade in when a room starts, fade out through a door ---------------
if (room_fade > 0 || exit_fade > 0) {
    draw_set_alpha(max(room_fade, exit_fade));
    draw_set_colour(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
}

draw_set_colour(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
