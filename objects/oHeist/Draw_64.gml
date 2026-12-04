// =====================================================================
//  oHeist -> Draw GUI
//  Results card, shown after an escape or a failed heist. Win and loss
//  share one layout: verdict, ledger, the next morning's newspaper, and a
//  full-contrast prompt, all inside one panel.
// =====================================================================

if (state == "active") exit;

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();
var _won = (state == "won");
var _cx = _gw * 0.5;
var _accent = _won ? UI_MOSS : UI_RED;

// Slide the card in over the first few frames.
var _in = min(1, card_timer / 18);
var _oy = round((1 - _in) * (1 - _in) * 40);

// --- Dim the frozen level ---------------------------------------------
draw_set_colour(UI_INK);
draw_set_alpha(0.82 * _in);
draw_rectangle(0, 0, _gw, _gh, false);
draw_set_alpha(1);
ui_vignette(_gw, _gh, _in);

// --- Card -------------------------------------------------------------
var _px1 = _cx - 380;
var _px2 = _cx + 380;
var _py1 = 64 + _oy;
var _py2 = 704 + _oy;
ui_panel(_px1, _py1, _px2, _py2, UI_SOOT, 0.97, _accent);

// Verdict: bold label font, not the condensed display font, so it reads
// at a glance.
ui_text(_cx, _py1 + 34, _won ? "JOB COMPLETE" : "JOB FAILED", global.font_ui, 2, _accent, fa_center, fa_middle, 1);
ui_text(_cx, _py1 + 52, card_title, global.font_ui, 6, _won ? UI_BONE : UI_RED, fa_center, fa_top, 1);
ui_text_wrap(_cx, _py1 + 124, card_line, global.font_body, 2, UI_DUST, fa_center, 1, 620);
ui_rule(_px1 + 50, _px2 - 50, _py1 + 186, UI_ASH, 1);

// --- Ledger -------------------------------------------------------------
var _lx = _px1 + 80;
var _rx = _px2 - 80;
var _ry = _py1 + 220;
if (_won) {
    ui_text(_lx, _ry, "STOLEN", global.font_ui, 3, UI_DUST, fa_left, fa_middle, 1);
    // The haul counts up as the card settles.
    var _count_k = clamp((card_timer - 18) / 50, 0, 1);
    ui_text(_rx, _ry, ui_money(round(loot * _count_k)), global.font_ui, 4, UI_BONE, fa_right, fa_middle, 1);
    ui_text(_lx, _ry + 46, "TIME LEFT", global.font_ui, 3, UI_DUST, fa_left, fa_middle, 1);
    ui_text(_rx, _ry + 46, frames_to_clock(time_left), global.font_ui, 3, UI_BONE, fa_right, fa_middle, 1);
} else {
    ui_text(_lx, _ry, "LOST", global.font_ui, 3, UI_DUST, fa_left, fa_middle, 1);
    ui_text(_rx, _ry, ui_money(loot), global.font_ui, 4, UI_RED, fa_right, fa_middle, 1);
    ui_text(_lx, _ry + 46, "NOTHING FROM THIS JOB REACHES THE BANK", global.font_ui, 2, UI_DUST, fa_left, fa_middle, 1);
}
ui_rule(_lx, _rx, _ry + 76, UI_ASH, 1);
ui_text(_lx, _ry + 106, "BANK BALANCE", global.font_ui, 3, UI_DUST, fa_left, fa_middle, 1);
ui_text(_rx, _ry + 106, ui_money(global.bank_balance), global.font_ui, 4, UI_RED, fa_right, fa_middle, 1);

// --- The morning paper ----------------------------------------------------
// Dark ink on paper, drawn without drop shadows (they smeared the text).
if (card_news != "") {
    var _nx1 = _px1 + 60;
    var _nx2 = _px2 - 60;
    var _ny1 = _py1 + 380;
    var _ny2 = _ny1 + 132;
    draw_set_colour(UI_INK);
    draw_rectangle(_nx1 + 5, _ny1 + 5, _nx2 + 5, _ny2 + 5, false);
    draw_set_colour(make_colour_rgb(232, 224, 204));
    draw_rectangle(_nx1, _ny1, _nx2, _ny2, false);
    ui_text_plain(_cx, _ny1 + 26, "THE DAILY BLEAT", global.font_ui, 4, UI_INK, fa_center, fa_middle, 1);
    draw_set_colour(UI_INK);
    draw_rectangle(_nx1 + 18, _ny1 + 48, _nx2 - 18, _ny1 + 49, false);
    draw_rectangle(_nx1 + 18, _ny1 + 52, _nx2 - 18, _ny1 + 52, false);

    var _headline = string_replace(card_news, "THE DAILY BLEAT: ", "");
    draw_set_font(global.font_ui);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    draw_set_colour(UI_OXBLOOD);
    draw_text_ext_transformed(_cx, _ny1 + 66, _headline, string_height("A") + 4,
                              (_nx2 - _nx1 - 40) / 2, 2, 2, 0);
}

// --- Prompt (full contrast, inside the card) -------------------------------
if (card_timer > 45) {
    var _prompt = (_won && !flag_get("wolf_report_seen"))
                ? "HEAR THE WOLF'S REPORT"
                : "RETURN TO THE FARM";
    ui_rule(_px1 + 50, _px2 - 50, _py2 - 70, UI_ASH, 1);
    input_draw_hints(_cx, _py2 - 36, [["confirm", _prompt]], 1.3, UI_BONE, 1);
    // A small blinking marker draws the eye without fading the prompt.
    if ((current_time div 400) mod 2 == 0) {
        draw_set_colour(_accent);
        draw_triangle(_px2 - 74, _py2 - 44, _px2 - 74, _py2 - 28, _px2 - 64, _py2 - 36, false);
    }
}

draw_set_colour(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
