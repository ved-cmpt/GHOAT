// =====================================================================
//  oUpgradeMenu -> Draw GUI
//  The Elder's shop in the Night Ledger style: two tabs (goat gear and
//  the farm), one card per upgrade, the bank balance in vault red.
// =====================================================================

if (!is_open) exit;

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();

// --- Dim background ---------------------------------------------------
draw_set_colour(UI_INK);
draw_set_alpha(0.82);
draw_rectangle(0, 0, _gw, _gh, false);
draw_set_alpha(1);
ui_vignette(_gw, _gh, 1);

// --- Frame ------------------------------------------------------------
var _mx1 = 40;
var _my1 = 40;
var _mx2 = _gw - 40;
var _my2 = _gh - 40;
ui_panel(_mx1, _my1, _mx2, _my2, UI_SOOT, 0.97, UI_RED);

// --- Header -----------------------------------------------------------
ui_text(_mx1 + 48, _my1 + 22, "THE ELDER'S SHOP", global.font_title, 5, UI_BONE, fa_left, fa_top, 1);
ui_text(_mx2 - 48, _my1 + 36, "BANK", global.font_ui, 2, UI_DUST, fa_right, fa_top, 1);
ui_text(_mx2 - 48, _my1 + 56, ui_money(global.bank_balance), global.font_ui, 4, UI_RED, fa_right, fa_top, 1);

// Tabs, on their own row under the heading. The active tab gets the same
// red marker as the menus, never an underline.
for (var t = 0; t < 2; t++) {
    var _tr = tab_rect(t);
    var _on = (tab == t);
    var _ty = (_tr.y1 + _tr.y2) * 0.5;
    if (_on) {
        draw_set_colour(UI_RED);
        draw_rectangle(_tr.x1 - 22, _ty - 11, _tr.x1 - 16, _ty + 9, false);
    }
    ui_text(_tr.x1, _ty, (t == 0) ? "GOAT GEAR" : "THE FARM", global.font_ui, 3,
            _on ? UI_BONE : UI_SMOKE, fa_left, fa_middle, 1);
}
input_draw_badge(tab_rect(1).x2 + 22, (tab_rect(1).y1 + tab_rect(1).y2) * 0.5, "tab", 1, 0.8);
ui_rule(_mx1 + 48, _mx2 - 48, 222, UI_ASH, 1);

// --- Farm promo -------------------------------------------------------
// GOAT GEAR has three cards, so the right-hand side points at the farm.
if (tab == 0) {
    var _farm_x1 = slot_rect(array_length(global.upgrades) - 1).x2 + slot_gap;
    draw_farm_promo(_farm_x1, start_y, _mx2 - 30, start_y + slot_h);
}

// --- Cards ------------------------------------------------------------
var _list = current_list();
for (var i = 0; i < array_length(_list); i++) {
    var _up   = _list[i];
    var _r    = slot_rect(i);
    var _sel  = (i == sel);
    var _tier = _up.tier; // 0 locked, 1 available, 2 owned
    var _lift = _sel ? -6 : 0;
    var _x1 = _r.x1;
    var _y1 = _r.y1 + _lift;
    var _x2 = _r.x2;
    var _y2 = _r.y2 + _lift;
    var _ix = (_x1 + _x2) * 0.5;

    // No coloured bars: selection is a brighter card with a bone outline.
    ui_panel(_x1, _y1, _x2, _y2, _sel ? make_colour_rgb(42, 36, 48) : UI_INK, 0.98, -1);
    if (_sel) ui_panel_border(_x1, _y1, _x2, _y2, UI_BONE, false);
    if (buy_flash > 0 && i == buy_flash_index) {
        draw_set_alpha(buy_flash * 0.5);
        draw_set_colour(UI_BONE);
        draw_rectangle(_x1 + 2, _y1 + 2, _x2 - 2, _y2 - 2, false);
        draw_set_alpha(1);
    }

    // Icon (sIcon*, 32 px drawn at 3x).
    var _iy = _y1 + 72;
    var _ia = (_tier == 0) ? 0.3 : 1;
    if (sprite_exists(_up.sprite)) {
        draw_sprite_ext(_up.sprite, 0, _ix, _iy, 3, 3, 0, c_white, _ia);
    }
    if (_tier == 0) draw_lock(_x2 - 26, _y1 + 30, UI_SMOKE);

    // Name, then cost or status.
    ui_text(_ix, _y1 + 140, _up.name, global.font_ui, 2, (_tier == 0) ? UI_SMOKE : UI_BONE, fa_center, fa_middle, 1);
    var _cy = _y1 + 176;
    if (_tier == 0) {
        ui_text(_ix, _cy, "LOCKED", global.font_ui, 3, UI_SMOKE, fa_center, fa_middle, 1);
        ui_text(_ix, _cy + 30, "Buy the one before first", global.font_body, 1, UI_SMOKE, fa_center, fa_middle, 1);
    } else if (_tier == 1) {
        ui_text(_ix, _cy, ui_money(_up.cost), global.font_ui, 3, UI_BONE, fa_center, fa_middle, 1);
        if (global.bank_balance >= _up.cost) {
            ui_text(_ix, _cy + 30, "AFFORDABLE", global.font_ui, 2, UI_MOSS, fa_center, fa_middle, 1);
        } else {
            ui_text(_ix, _cy + 30, "NEED " + ui_money(_up.cost - global.bank_balance) + " MORE",
                    global.font_ui, 2, UI_RED, fa_center, fa_middle, 1);
        }
    } else {
        ui_text(_ix, _cy, "OWNED", global.font_ui, 3, UI_MOSS, fa_center, fa_middle, 1);
    }

    // Description, only on the selected card.
    if (_sel && _tier > 0) {
        ui_text_wrap(_ix, _y2 - 62, _up.desc, global.font_body, 1, UI_DUST, fa_center, 1, slot_w - 24);
    }
}

// --- Purchase feedback ------------------------------------------------
if (confirm_timer > 0) {
    ui_text(_gw * 0.5, start_y + slot_h + 44, confirm_text, global.font_ui, 3,
            confirm_good ? UI_MOSS : UI_RED, fa_center, fa_middle, min(confirm_timer / 20, 1));
}

// --- Footer hints -----------------------------------------------------
input_draw_hints(_gw * 0.5, _my2 - 30,
                 [["move", "SELECT"], ["confirm", "BUY"], ["tab", (tab == 0) ? "FARM" : "GOAT GEAR"], ["back", "CLOSE"]],
                 1, UI_DUST, 0.9);

draw_set_alpha(1);
draw_set_colour(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
