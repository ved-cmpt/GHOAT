// =====================================================================
//  oDialogue -> Draw GUI
//  Storybook layout: both characters stand behind one speech box. The
//  speaker is lit and animated; the listener is dimmed. Only the active
//  speaker's box is shown, so there is never an empty "..." bubble.
// =====================================================================

if (array_length(lines) <= 0) exit;

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();
var _e  = ease_out(clamp(open_t, 0, 1));
var _spk = speakers[$ active_side];
var _accent = UI_RED;
if (!is_undefined(_spk) && variable_struct_exists(_spk, "tag_border")) _accent = _spk.tag_border;

// --- Backdrop: the world dims behind the conversation ---------------------
draw_set_alpha(0.86 * _e);
draw_rectangle_colour(0, 0, _gw, _gh, UI_INK, UI_INK, make_colour_rgb(34, 24, 34), make_colour_rgb(34, 24, 34), false);
draw_set_alpha(1);

// A soft pool of light behind the speaker.
gpu_set_blendmode(bm_add);
draw_set_colour(make_colour_rgb(60, 40, 48));
draw_set_alpha(0.5 * _e);
draw_circle((active_side == "left") ? left_x : right_x, portrait_bottom - 220, 260, false);
gpu_set_blendmode(bm_normal);
draw_set_alpha(1);

// --- Portraits: the listener first, so the speaker is always on top -------
var _other = (active_side == "left") ? "right" : "left";
draw_portrait(_other);
draw_portrait(active_side);

// --- Speech box (slides up) ------------------------------------------------
var _oy = round((1 - _e) * 220);
var _x1 = box_x1;
var _x2 = box_x2;
var _y1 = box_y1 + _oy;
var _y2 = box_y2 + _oy;
ui_panel(_x1, _y1, _x2, _y2, UI_SOOT, 0.97, _accent);

// Name plate on the speaker's side of the top edge.
if (!is_undefined(_spk)) {
    var _nw = ui_width(_spk.name, global.font_ui, 3) + 32;
    var _nx = (active_side == "left") ? _x1 + 28 : _x2 - 28 - _nw;
    draw_set_colour(_accent);
    draw_rectangle(_nx, _y1 - 18, _nx + _nw, _y1 + 14, false);
    ui_text(_nx + 16, _y1 - 2, _spk.name, global.font_ui, 3, UI_BONE, fa_left, fa_middle, 1);
}

// Typed text, one glyph at a time. *Emphasised* words are red and wobble.
var _shown = floor(chars);
for (var i = 0; i < min(_shown, array_length(glyphs)); i++) {
    var _g = glyphs[i];
    if (_g.ch == " ") continue;
    var _gy = text_y + _g.y + _oy;
    var _col = UI_BONE;
    if (_g.emph) {
        _col = UI_RED;
        _gy += round(sin(anim_t / 5 + i * 0.7) * 2);
    }
    ui_text(text_x + _g.x, _gy, _g.ch, global.font_body, body_scale, _col, fa_left, fa_top, 1);
}

// Continue marker once the line is complete.
if (_shown >= array_length(glyphs) && state == "talking") {
    var _blink = (sin(anim_t / 9) + 1) * 0.5;
    draw_set_alpha(0.4 + 0.6 * _blink);
    draw_set_colour(_accent);
    draw_triangle(_x2 - 40, _y2 - 30, _x2 - 22, _y2 - 30, _x2 - 31, _y2 - 19 + round(_blink * 2), false);
    draw_set_alpha(1);
}

// --- Footer -------------------------------------------------------------------
input_draw_hints(_gw * 0.5, 746 + _oy, [["confirm", "CONTINUE"], ["back", "SKIP"]], 1, UI_DUST, 0.9 * _e);
ui_vignette(_gw, _gh, _e);

draw_set_colour(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
