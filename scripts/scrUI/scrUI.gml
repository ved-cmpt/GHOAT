// =====================================================================
//  scrUI
//  The "Night Ledger" look (docs/ART_DIRECTION.md): palette tokens, the
//  three pixel fonts, and the shared pieces every screen is built from:
//  text, notched panels, menu rows, sliders, vignette and scanlines.
//  Change a colour here and every menu, the HUD and the shop follow.
// =====================================================================

// --- Palette ------------------------------------------------------------
#macro UI_INK      make_colour_rgb(20, 18, 24)
#macro UI_SOOT     make_colour_rgb(31, 27, 36)
#macro UI_ASH      make_colour_rgb(59, 52, 64)
#macro UI_SMOKE    make_colour_rgb(107, 97, 112)
#macro UI_DUST     make_colour_rgb(169, 157, 140)
#macro UI_BONE     make_colour_rgb(236, 227, 207)
#macro UI_RED      make_colour_rgb(200, 52, 58)
#macro UI_OXBLOOD  make_colour_rgb(122, 31, 38)
#macro UI_EMBER    make_colour_rgb(232, 168, 64)
#macro UI_MOSS     make_colour_rgb(141, 180, 110)

/// @desc Creates the pixel fonts from their sprite strips. Safe to call
///       often: only the first call does anything.
function ui_init() {
    if (variable_global_exists("ui_ready")) return;
    global.ui_ready = true;

    var _map = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~";
    global.font_ui    = font_add_sprite_ext(sFontUI,    _map, true, 1);  // labels, buttons, HUD
    global.font_body  = font_add_sprite_ext(sFontBody,  _map, true, 1);  // dialogue, paragraphs
    global.font_title = font_add_sprite_ext(sFontTitle, _map, true, 1);  // headings
}

/// @desc Pixel fonts only look right at whole-number scales.
function ui_scale(_s) {
    return max(1, round(_s));
}

/// @desc Text with a hard one-pixel (per scale) ink shadow.
function ui_text(_x, _y, _str, _font, _scale, _col, _halign, _valign, _alpha) {
    ui_init();
    var _s = ui_scale(_scale);
    draw_set_font(_font);
    draw_set_halign(_halign);
    draw_set_valign(_valign);
    draw_set_alpha(_alpha);
    draw_set_colour(UI_INK);
    draw_text_transformed(round(_x) + _s, round(_y) + _s, _str, _s, _s, 0);
    draw_set_colour(_col);
    draw_text_transformed(round(_x), round(_y), _str, _s, _s, 0);
    draw_set_alpha(1);
}

/// @desc Wrapped text (`_w` is the wrap width in screen pixels).
function ui_text_wrap(_x, _y, _str, _font, _scale, _col, _halign, _alpha, _w) {
    ui_init();
    var _s = ui_scale(_scale);
    draw_set_font(_font);
    draw_set_halign(_halign);
    draw_set_valign(fa_top);
    var _sep = string_height("A") + 3;
    draw_set_alpha(_alpha);
    draw_set_colour(UI_INK);
    draw_text_ext_transformed(round(_x) + _s, round(_y) + _s, _str, _sep, _w / _s, _s, _s, 0);
    draw_set_colour(_col);
    draw_text_ext_transformed(round(_x), round(_y), _str, _sep, _w / _s, _s, _s, 0);
    draw_set_alpha(1);
}

/// @desc Width of a string in screen pixels.
function ui_width(_str, _font, _scale) {
    ui_init();
    draw_set_font(_font);
    return string_width(_str) * ui_scale(_scale);
}

/// @desc Line height of a font in screen pixels.
function ui_line(_font, _scale) {
    ui_init();
    draw_set_font(_font);
    return string_height("A") * ui_scale(_scale);
}

/// @desc The 2 px notched outline of a panel in one colour. With _top_only
///       it draws just the top edge and both top corner cuts, corner to
///       corner, which is how every panel shows its accent colour.
function ui_panel_border(_x1, _y1, _x2, _y2, _col, _top_only) {
    var _n = 8;
    draw_set_colour(_col);
    for (var i = 0; i < 2; i++) {
        draw_line(_x1 + _n, _y1 + i, _x2 - _n, _y1 + i);
        draw_line(_x1 + i, _y1 + _n, _x1 + _n, _y1 + i);
        draw_line(_x2 - i, _y1 + _n, _x2 - _n, _y1 + i);
        if (!_top_only) {
            draw_line(_x1 + _n, _y2 - i, _x2 - _n, _y2 - i);
            draw_line(_x1 + i, _y1 + _n, _x1 + i, _y2 - _n);
            draw_line(_x2 - i, _y1 + _n, _x2 - i, _y2 - _n);
            draw_line(_x1 + i, _y2 - _n, _x1 + _n, _y2 - i);
            draw_line(_x2 - i, _y2 - _n, _x2 - _n, _y2 - i);
        }
    }
}

/// @desc A flat panel with notched corners, like a stamped bank ticket.
///       One rule for every panel: _accent (-1 for none) recolours the
///       panel's top edge from corner to corner. Nothing is drawn inside.
function ui_panel(_x1, _y1, _x2, _y2, _fill, _alpha, _accent) {
    var _n = 8;  // corner notch
    draw_set_alpha(_alpha);
    draw_set_colour(_fill);
    draw_rectangle(_x1 + _n, _y1, _x2 - _n, _y2, false);
    draw_rectangle(_x1, _y1 + _n, _x2, _y2 - _n, false);
    draw_triangle(_x1, _y1 + _n, _x1 + _n, _y1, _x1 + _n, _y1 + _n, false);
    draw_triangle(_x2, _y1 + _n, _x2 - _n, _y1, _x2 - _n, _y1 + _n, false);
    draw_triangle(_x1, _y2 - _n, _x1 + _n, _y2, _x1 + _n, _y2 - _n, false);
    draw_triangle(_x2, _y2 - _n, _x2 - _n, _y2, _x2 - _n, _y2 - _n, false);

    draw_set_alpha(min(1, _alpha + 0.1));
    ui_panel_border(_x1, _y1, _x2, _y2, UI_ASH, false);
    if (_accent != -1) {
        draw_set_alpha(1);
        ui_panel_border(_x1, _y1, _x2, _y2, _accent, true);
    }
    draw_set_alpha(1);
}

/// @desc Text without the drop shadow, for dark-on-light text (the
///       newspaper) and for HUD text sitting on its own backing plate.
function ui_text_plain(_x, _y, _str, _font, _scale, _col, _halign, _valign, _alpha) {
    ui_init();
    var _s = ui_scale(_scale);
    draw_set_font(_font);
    draw_set_halign(_halign);
    draw_set_valign(_valign);
    draw_set_alpha(_alpha);
    draw_set_colour(_col);
    draw_text_transformed(round(_x), round(_y), _str, _s, _s, 0);
    draw_set_alpha(1);
}

/// @desc A dark backing plate for HUD text, so it reads on any background.
function ui_plate(_x1, _y1, _x2, _y2, _alpha) {
    draw_set_alpha(_alpha);
    draw_set_colour(UI_INK);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(1);
}

/// @desc A thin horizontal rule.
function ui_rule(_x1, _x2, _y, _col, _alpha) {
    draw_set_alpha(_alpha);
    draw_set_colour(_col);
    draw_rectangle(_x1, _y, _x2, _y + 1, false);
    draw_set_alpha(1);
}

/// @desc One row of a text-list menu. The selected row gets the vault-red
///       bar and shifts right. _tag is optional right-aligned text drawn at
///       _tag_x ("" for none). Returns the row's height.
function ui_menu_item(_x, _y, _label, _selected, _enabled, _tag, _tag_x, _anim) {
    var _s     = 3;
    var _h     = ui_line(global.font_ui, _s);
    var _shift = _selected ? round(10 * _anim) : 0;
    var _col   = _enabled ? (_selected ? UI_BONE : UI_DUST) : UI_SMOKE;

    if (_selected) {
        draw_set_colour(UI_RED);
        draw_rectangle(_x - 22, _y - _h * 0.5 + 2, _x - 16, _y + _h * 0.5 - 4, false);
    }
    ui_text(_x + _shift, _y, _label, global.font_ui, _s, _col, fa_left, fa_middle, 1);
    if (_tag != "") {
        ui_text(_tag_x, _y, _tag, global.font_ui, 2, _selected ? UI_RED : UI_SMOKE, fa_right, fa_middle, 1);
    }
    return _h;
}

/// @desc Horizontal slider from _x1 to _x2 showing _value (0..1).
function ui_slider(_x1, _x2, _y, _value, _active) {
    draw_set_colour(UI_INK);
    draw_rectangle(_x1, _y - 3, _x2, _y + 3, false);
    draw_set_colour(_active ? UI_RED : UI_ASH);
    draw_rectangle(_x1, _y - 3, _x1 + (_x2 - _x1) * clamp(_value, 0, 1), _y + 3, false);
    var _kx = _x1 + (_x2 - _x1) * clamp(_value, 0, 1);
    draw_set_colour(UI_BONE);
    draw_rectangle(_kx - 3, _y - 8, _kx + 3, _y + 8, false);
}

/// @desc Darkens the screen edges.
function ui_vignette(_w, _h, _strength) {
    var _bands = 10;
    for (var i = 0; i < _bands; i++) {
        var _t = i / _bands;
        var _a = _strength * (1 - _t) * (1 - _t) * 0.35;
        var _m = round(_t * min(_w, _h) * 0.28);
        draw_set_alpha(_a);
        draw_set_colour(c_black);
        draw_rectangle(0, 0, _w, _m, false);
        draw_rectangle(0, _h - _m, _w, _h, false);
        draw_rectangle(0, 0, _m, _h, false);
        draw_rectangle(_w - _m, 0, _w, _h, false);
    }
    draw_set_alpha(1);
}

/// @desc Very faint CRT scanlines, for menu screens only.
function ui_scanlines(_w, _h, _alpha) {
    draw_set_alpha(_alpha);
    draw_set_colour(c_black);
    for (var _y = 0; _y < _h; _y += 3) {
        draw_line(0, _y, _w, _y);
    }
    draw_set_alpha(1);
}

/// @desc A small heart for the HUD, 2 px pixel grid. _full false draws it empty.
function ui_heart(_x, _y, _full) {
    var _rows = ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"];
    var _p = 4;
    for (var r = 0; r < array_length(_rows); r++) {
        var _row = _rows[r];
        for (var c = 1; c <= string_length(_row); c++) {
            if (string_char_at(_row, c) != "1") continue;
            var _px = _x + (c - 1) * _p;
            var _py = _y + r * _p;
            draw_set_colour(UI_INK);
            draw_rectangle(_px + 2, _py + 2, _px + _p + 1, _py + _p + 1, false);
            draw_set_colour(_full ? UI_RED : UI_ASH);
            draw_rectangle(_px, _py, _px + _p - 1, _py + _p - 1, false);
        }
    }
    // A highlight pixel on full hearts.
    if (_full) {
        draw_set_colour(make_colour_rgb(240, 120, 120));
        draw_rectangle(_x + _p, _y + _p, _x + _p * 2 - 1, _y + _p * 2 - 1, false);
    }
}

/// @desc Formats a money amount with thousands separators: 12500 -> "$12,500".
function ui_money(_amount) {
    var _n = string(floor(abs(_amount)));
    var _out = "";
    var _len = string_length(_n);
    for (var i = 1; i <= _len; i++) {
        _out += string_char_at(_n, i);
        var _left = _len - i;
        if (_left > 0 && _left mod 3 == 0) _out += ",";
    }
    return ((_amount < 0) ? "-$" : "$") + _out;
}

/// @desc Shakes the camera for a moment (oPlayer applies it). Bigger
///       values win over smaller ones already running.
function screen_shake(_amount) {
    if (!variable_global_exists("shake")) global.shake = 0;
    global.shake = max(global.shake, _amount);
}
