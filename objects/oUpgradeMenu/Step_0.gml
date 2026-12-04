// =====================================================================
//  oUpgradeMenu -> Step
// =====================================================================

if (!is_open) exit;

// Close on ESC / B / CIRCLE. Eat the press, so the pause menu (which
// also listens for ESC) doesn't open on the same frame.
if (input_pressed("back") || input_pressed("pause")) {
    input_consume();
    close_menu();
    exit;
}

// Switch between the goat and farm tabs (TAB, LB / L1)
if (input_pressed("tab")) {
    tab = 1 - tab;
    sel = 0;
    sfx(snd_ui_move, 1, 0);
}

// Navigation
var _count = array_length(current_list());
if (input_pressed("left")) {
    sel = (sel - 1 + _count) mod _count;
    sfx(snd_ui_move, 1, 0);
}
if (input_pressed("right")) {
    sel = (sel + 1) mod _count;
    sfx(snd_ui_move, 1, 0);
}

// Mouse: hover picks a card, clicking the selected card buys it, and the
// tab names switch tabs.
var _mx = device_mouse_x_to_gui(0);
var _my = device_mouse_y_to_gui(0);
var _click = mouse_check_button_pressed(mb_left);
var _buy_click = false;
for (var t = 0; t < 2; t++) {
    var _tr = tab_rect(t);
    if (_click && point_in_rectangle(_mx, _my, _tr.x1 - 8, _tr.y1, _tr.x2 + 8, _tr.y2 + 6) && tab != t) {
        tab = t;
        sel = 0;
        _click = false;
    }
}
_count = array_length(current_list());
for (var i = 0; i < _count; i++) {
    var _r = slot_rect(i);
    if (point_in_rectangle(_mx, _my, _r.x1, _r.y1, _r.x2, _r.y2)) {
        if (_click) {
            if (sel == i) _buy_click = true;
            sel = i;
        } else if (_mx != mouse_prev_x || _my != mouse_prev_y) {
            sel = i;
        }
    }
}
mouse_prev_x = _mx;
mouse_prev_y = _my;

// Confirm purchase
if (input_pressed("confirm") || _buy_click) {
    try_buy();
}

// Confirm timer for visual feedback
if (confirm_timer > 0) confirm_timer--;
if (buy_flash > 0) buy_flash = max(0, buy_flash - 0.06);
