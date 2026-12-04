// =====================================================================
//  oStoryIntro -> Draw GUI
// =====================================================================

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();
var _count = array_length(panels);

draw_set_colour(UI_INK);
draw_rectangle(0, 0, _gw, _gh, false);

if (index < _count) {
    var _p = panels[index];

    // The panel drifts a few pixels while it is on screen.
    var _drift = round(sin(t / 240) * 3);
    var _px = (_gw - sprite_get_width(sStoryPanels)) div 2 + _drift;
    draw_sprite(sStoryPanels, _p.frame, _px, 14);

    // Caption, typed out.
    var _shown = string_copy(_p.text, 1, floor(chars));
    ui_text_wrap(_gw * 0.5, 672, _shown, global.font_body, 2, UI_BONE, fa_center, 1, 1120);

    // Progress pips.
    for (var i = 0; i < _count; i++) {
        draw_set_colour((i == index) ? UI_RED : ((i < index) ? UI_DUST : UI_ASH));
        draw_rectangle(_gw - 40 - (_count - i) * 18, 30, _gw - 40 - (_count - i) * 18 + 10, 34, false);
    }
} else {
    // Closing card.
    var _a = min(1, t / 40);
    ui_text(_gw * 0.5, _gh * 0.5 - 70, "GHOAT", global.font_title, 10, UI_BONE, fa_center, fa_middle, _a);
    ui_rule(_gw * 0.5 - 150, _gw * 0.5 + 150, _gh * 0.5 + 6, UI_RED, _a);
    ui_text(_gw * 0.5, _gh * 0.5 + 40, "GREATEST HEIST OF ALL TIME", global.font_ui, 3, UI_DUST, fa_center, fa_middle, _a);
}

input_draw_hints(_gw * 0.5, _gh - 18, [["confirm", "NEXT"], ["back", "SKIP"]], 1, UI_DUST, 0.75);

if (fade > 0) {
    draw_set_alpha(fade);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1);
}

ui_vignette(_gw, _gh, 0.8);
draw_set_colour(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
