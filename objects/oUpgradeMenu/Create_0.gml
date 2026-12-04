// =====================================================================
//  oUpgradeMenu -> Create
//  Upgrade shop accessed from Elder goat in barn.
//  Goat and farm tabs, progressive unlocks. The upgrade lists and saving
//  live in scrGameState.
// =====================================================================

game_state_init();

// --- Menu State -------------------------------------------------------
is_open       = false;
sel           = 0;
tab           = 0;     // 0 = goat upgrades, 1 = farm upgrades
confirm_timer = 0;     // how long `confirm_text` stays on screen
confirm_text  = "";
confirm_good  = true;
buy_flash       = 0;   // white flash on a card just bought
buy_flash_index = -1;
mouse_prev_x  = 0;     // last cursor position, so a parked cursor
mouse_prev_y  = 0;     // doesn't fight the keys for the selection

// --- Layout -----------------------------------------------------------
slot_w   = 220;
slot_h   = 300;
slot_gap = 24;
start_x  = 88;
start_y  = 236;

// --- Helpers ----------------------------------------------------------
/// @desc GUI rect for slot _i
slot_rect = function(_i) {
    var _gw = display_get_gui_width();
    var _count = array_length(current_list());

    // Five slots do not fit at the fixed left margin, so centre the row.
    var _x0 = (_count > 4) ? max(24, (_gw - (_count * slot_w + (_count - 1) * slot_gap)) * 0.5)
                           : start_x;
    var _x1 = _x0 + _i * (slot_w + slot_gap);
    return { x1: _x1, y1: start_y, x2: _x1 + slot_w, y2: start_y + slot_h };
};

open_menu = function() {
    sfx(snd_ui_open, 1, 0);
    is_open = true;
    sel = 0;
    tab = 0;
    confirm_timer = 0;
    global.game_paused = true;
};

close_menu = function() {
    sfx(snd_ui_close, 1, 0);
    is_open = false;
    global.game_paused = false;
};

/// @desc The upgrades on the current tab.
current_list = function() {
    return (tab == 0) ? global.upgrades : global.farm_upgrades;
};

/// @desc Shows a short message under the slots.
show_confirm = function(_text, _good) {
    sfx(_good ? snd_buy : snd_ui_error, 1, 0);
    confirm_text  = _text;
    confirm_good  = _good;
    confirm_timer = 120;
};

/// @desc Try to purchase selected upgrade
try_buy = function() {
    var _list = current_list();
    var _up = _list[sel];

    if (_up.tier >= 2) { // Already owned
        show_confirm("You already own that.", false);
        return;
    }
    if (_up.tier == 0) { // Locked
        show_confirm("Buy the previous upgrade first.", false);
        return;
    }
    if (global.bank_balance < _up.cost) { // Can't afford
        show_confirm("Not enough money. Rob something.", false);
        return;
    }

    global.bank_balance -= _up.cost;
    _up.tier = 2; // Owned

    // Unlock next upgrade if exists
    if (sel < array_length(_list) - 1) {
        var _next = _list[sel + 1];
        if (_next.tier == 0) _next.tier = 1; // Available
    }

    show_confirm(_up.name + " PURCHASED!", true);
    buy_flash = 1;
    buy_flash_index = sel;
    flag_set("tip_spend");

    // Save
    save_game();
};

/// @desc Old helper kept for anything that still calls it.
draw_ui_text = function(_x, _y, _str, _scale, _col, _halign, _alpha) {
    gui_text(_x, _y, _str, _scale, _col, _halign, _alpha);
};

/// @desc GUI rect of tab _i (0 goat gear, 1 the farm), for drawing and clicks.
tab_rect = function(_i) {
    var _x = 112 + _i * 230;
    return { x1: _x, y1: 168, x2: _x + ((_i == 0) ? 160 : 140), y2: 198 };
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

/// @desc Card on the goat tab that points players at the farm tab and
///       lists what is waiting there.
draw_farm_promo = function(_x1, _y1, _x2, _y2) {
    var _cx = (_x1 + _x2) * 0.5;
    ui_panel(_x1, _y1, _x2, _y2, UI_INK, 0.95, -1);

    // The farm improvements, as a row of small icons.
    var _farm_icons = global.farm_upgrades;
    var _n_icons = array_length(_farm_icons);
    for (var k = 0; k < _n_icons; k++) {
        var _icx = _cx + (k - (_n_icons - 1) * 0.5) * 70;
        draw_sprite_ext(_farm_icons[k].sprite, 0, _icx, _y1 + 62, 2, 2, 0, c_white,
                        (_farm_icons[k].tier == 2) ? 1 : 0.55);
    }

    var _farm = global.farm_upgrades;
    var _count = array_length(_farm);

    ui_text(_cx, _y1 + 108, "THE FAMILY FARM  /  " + string(_count) + " IMPROVEMENTS",
            global.font_ui, 2, UI_MOSS, fa_center, fa_middle, 1);
    // Every improvement, with its price (or OWNED).
    for (var i = 0; i < _count; i++) {
        var _ly = _y1 + 140 + i * 24;
        var _owned = (_farm[i].tier == 2);
        ui_text(_x1 + 40, _ly, _farm[i].name, global.font_ui, 2, _owned ? UI_MOSS : UI_BONE, fa_left, fa_middle, 0.95);
        ui_text(_x2 - 40, _ly, _owned ? "OWNED" : ui_money(_farm[i].cost), global.font_ui, 2,
                _owned ? UI_MOSS : UI_DUST, fa_right, fa_middle, 0.95);
    }
    input_draw_hints(_cx, _y2 - 26, [["tab", "VISIT"]], 1, UI_BONE, 1);
};
