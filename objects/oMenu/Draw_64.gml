// =====================================================================
//  oMenu -> Draw GUI
// =====================================================================

// The story intro draws the whole screen while it plays.
if (instance_exists(oStoryIntro)) exit;

var _gw = display_get_gui_width();
var _gh = display_get_gui_height();

draw_set_alpha(1);

switch (menu_screen) {
    // ------------------------------------------------------------------
    case "splash":
        draw_backdrop(true, 0);
        draw_logo(132, 150, 10);

        var _blink = 0.55 + 0.45 * sin(anim_t / 18);
        input_draw_hints(380, 560, [["confirm", "PRESS TO BEGIN"]], 1.5, UI_BONE, _blink);

        ui_text(_gw - 24, _gh - 22, GAME_VERSION, global.font_ui, 2, UI_SMOKE, fa_right, fa_middle, 1);
        break;

    // ------------------------------------------------------------------
    case "title":
    case "start":
        draw_backdrop(true, 0.15);
        draw_logo(132, 96, 8);

        if (menu_screen == "title") {
            for (var i = 0; i < array_length(title_items); i++) {
                ui_menu_item(list_x, list_y0 + i * list_dy, title_items[i].label,
                             i == sel, true, "", 0, sel_anim);
            }
        } else {
            ui_text(list_x - 22, list_y0 - 52, "START GAME", global.font_ui, 2, UI_RED, fa_left, fa_middle, 1);
            for (var i = 0; i < array_length(start_items); i++) {
                var _it = start_items[i];
                ui_menu_item(list_x, list_y0 + i * list_dy, _it.label, i == sel, true,
                             _it.tag, list_x + 560, sel_anim);
            }
        }

        input_draw_hints(300, _gh - 34, [["nav", "SELECT"], ["confirm", "CONFIRM"], ["back", "BACK"]],
                         1, UI_DUST, 0.9);
        ui_text(_gw - 24, _gh - 34, GAME_VERSION, global.font_ui, 2, UI_SMOKE, fa_right, fa_middle, 1);
        break;

    // ------------------------------------------------------------------
    case "confirm":
        draw_backdrop(false, 0.55);
        ui_panel(683 - 300, 230, 683 + 300, 560, UI_SOOT, 0.96, UI_RED);
        ui_text(683, 280, "START A NEW GAME?", global.font_title, 4, UI_BONE, fa_center, fa_middle, 1);
        ui_text_wrap(683, 320, "This erases your " + ui_money(global.bank_balance)
                     + ", your upgrades and your farm improvements.",
                     global.font_body, 2, UI_DUST, fa_center, 1, 480);
        for (var i = 0; i < array_length(confirm_items); i++) {
            var _cy = 430 + i * 50;
            var _on = (i == sel);
            if (_on) {
                draw_set_colour((i == 1) ? UI_RED : UI_ASH);
                draw_rectangle(683 - 200, _cy - 18, 683 + 200, _cy + 16, false);
            }
            ui_text(683, _cy, confirm_items[i], global.font_ui, 3, _on ? UI_BONE : UI_DUST, fa_center, fa_middle, 1);
        }
        break;

    // ------------------------------------------------------------------
    case "settings":
        draw_backdrop(false, 0.6);
        draw_heading(list_x - 22, 70, "SETTINGS", "AUDIO, DISPLAY AND TIPS");

        for (var i = 0; i < array_length(settings_rows); i++) {
            var _ry = 230 + i * 52;
            var _row = settings_rows[i];
            var _on = (i == sel);
            var _label = "";
            var _value = "";
            switch (_row) {
                case "volume":     _label = "MASTER VOLUME"; break;
                case "music":      _label = "MUSIC";         break;
                case "sfx":        _label = "SOUND FX";      break;
                case "fullscreen": _label = "FULLSCREEN";    _value = global.settings.fullscreen ? "ON" : "OFF"; break;
                case "fps":        _label = "SHOW FPS";      _value = global.settings.show_fps ? "ON" : "OFF"; break;
                case "tips":       _label = "TUTORIAL TIPS"; _value = global.tips_enabled ? "ON" : "OFF"; break;
                case "back":       _label = "BACK"; break;
            }
            ui_menu_item(list_x, _ry, _label, _on, true, "", 0, sel_anim);

            if (is_slider_row(_row)) {
                var _vr = volume_rect(i);
                var _pm = instance_find(oPauseMenu, 0);
                var _val = _pm.slider_value(_row);
                ui_slider(_vr.x1, _vr.x2, _ry, _val, _on);
                ui_text(_vr.x2 + 24, _ry, string(round(_val * 100)) + "%",
                        global.font_ui, 2, _on ? UI_BONE : UI_DUST, fa_left, fa_middle, 1);
            } else if (_value != "") {
                var _vx = list_x + 360;
                ui_text(_vx, _ry, "<", global.font_ui, 2, _on ? UI_RED : UI_ASH, fa_left, fa_middle, 1);
                ui_text(_vx + 70, _ry, _value, global.font_ui, 3,
                        (_value == "ON") ? UI_BONE : UI_SMOKE, fa_center, fa_middle, 1);
                ui_text(_vx + 140, _ry, ">", global.font_ui, 2, _on ? UI_RED : UI_ASH, fa_right, fa_middle, 1);
            }
        }

        input_draw_hints(_gw * 0.5, _gh - 34, [["nav", "SELECT"], ["move", "CHANGE"], ["back", "BACK"]],
                         1, UI_DUST, 0.9);
        break;

    // ------------------------------------------------------------------
    case "howto":
        draw_backdrop(false, 0.7);
        draw_heading(list_x - 22, 40, "HOW TO PLAY", "PICK A TOPIC TO SEE IT IN ACTION");

        var _n = array_length(howto_topics);
        for (var i = 0; i <= _n; i++) {
            var _hy = 196 + i * 46;
            if (i < _n) {
                var _tp = howto_topics[i];
                ui_menu_item(list_x, _hy, _tp.head, i == sel, true, "", 0, sel_anim);
                if (_tp.action != "") {
                    input_draw_badge(list_x + 190, _hy, _tp.action, 1, (i == sel) ? 1 : 0.6);
                }
            } else {
                ui_menu_item(list_x, _hy + 10, "BACK", i == sel, true, "", 0, sel_anim);
            }
        }

        // Demo stage on the right.
        var _dx1 = 560;
        var _dy1 = 170;
        var _dx2 = 1246;
        var _dy2 = 560;
        ui_panel(_dx1 - 10, _dy1 - 10, _dx2 + 10, _dy2 + 120, UI_SOOT, 0.95, UI_RED);
        var _topic = min(sel, _n - 1);
        draw_demo(_topic, _dx1, _dy1, _dx2, _dy2, demo_t);
        ui_text(_dx1 + 10, _dy2 + 22, howto_topics[_topic].head, global.font_ui, 3, UI_RED, fa_left, fa_middle, 1);
        ui_text_wrap(_dx1 + 10, _dy2 + 44, howto_topics[_topic].text, global.font_body, 2, UI_BONE, fa_left, 1, 660);

        input_draw_hints(_gw * 0.5, _gh - 26, [["nav", "TOPIC"], ["back", "BACK"]], 1, UI_DUST, 0.9);
        break;

    // ------------------------------------------------------------------
    case "levels":
        draw_backdrop(false, 0.72);
        draw_heading(60, 30, "THE JOB BOARD", "BEARINGTON CITY  /  FIVE BANKS  /  ONE GOAT");
        ui_text(_gw - 60, 56, "BANKED " + ui_money(global.bank_balance), global.font_ui, 3, UI_RED, fa_right, fa_middle, 1);
        ui_text(_gw - 60, 90, "JOBS DONE " + string(global.heists_completed) + "     BEST HAUL " + ui_money(global.best_haul),
                global.font_ui, 2, UI_DUST, fa_right, fa_middle, 1);

        // The route sits on its own panel, so the city behind it (and the
        // bank's neon sign) never collides with the labels.
        // Below the moon (which ends around y 244), so it is never clipped.
        var _rp_y1 = 252;
        var _rp_y2 = 472;
        ui_panel(60, _rp_y1, _gw - 60, _rp_y2, UI_INK, 0.92, -1);
        ui_text(84, _rp_y1 + 24, "THE ROUTE", global.font_ui, 2, UI_SMOKE, fa_left, fa_middle, 1);

        // One straight route, red where it is open.
        for (var i = 0; i < array_length(levels) - 1; i++) {
            var _a = level_node(i);
            var _b = level_node(i + 1);
            var _lit = (level_state(i + 1) == "open" || level_state(i + 1) == "done");
            draw_set_colour(_lit ? UI_RED : UI_ASH);
            var _gap = 56;
            var _sx1 = _a.x + _gap;
            var _sx2 = _b.x - _gap;
            if (_lit) {
                draw_rectangle(_sx1, _a.y - 2, _sx2, _a.y + 1, false);
            } else {
                for (var s = _sx1; s < _sx2; s += 20) {
                    draw_rectangle(s, _a.y - 2, min(s + 10, _sx2), _a.y + 1, false);
                }
            }
        }

        // Nodes, with every label and status line at the same height.
        for (var i = 0; i < array_length(levels); i++) {
            var _nd = level_node(i);
            var _st = level_state(i);
            var _on = (i == sel);
            var _shake = (i == denied_index && denied_timer > 0) ? sin(denied_timer * 2.2) * 8 * (denied_timer / 24) : 0;
            var _nx = _nd.x + _shake;
            var _r = _on ? 46 : 40;
            var _playable = (_st == "open" || _st == "done");

            if (_on) {
                var _pulse = 0.5 + 0.5 * sin(anim_t / 12);
                draw_set_alpha(0.35 + 0.4 * _pulse);
                draw_set_colour(_playable ? UI_RED : UI_SMOKE);
                draw_circle(_nx, _nd.y, _r + 8 + _pulse * 3, true);
                draw_circle(_nx, _nd.y, _r + 9 + _pulse * 3, true);
                draw_set_alpha(1);
            }
            draw_set_colour(UI_INK);
            draw_circle(_nx, _nd.y, _r + 4, false);
            draw_set_colour(_playable ? ((_st == "done") ? UI_OXBLOOD : UI_SOOT) : make_colour_rgb(28, 25, 32));
            draw_circle(_nx, _nd.y, _r, false);
            draw_set_colour(_playable ? (_on ? UI_RED : UI_BONE) : UI_ASH);
            draw_circle(_nx, _nd.y, _r, true);
            draw_circle(_nx, _nd.y, _r - 1, true);
            draw_circle(_nx, _nd.y, _r - 2, true);

            if (_playable) {
                ui_text(_nx, _nd.y, "0" + string(i + 1), global.font_ui, _on ? 5 : 4,
                        UI_BONE, fa_center, fa_middle, 1);
            } else {
                draw_lock(_nx, _nd.y - 2, UI_SMOKE);
            }
            if (_st == "done") draw_check_badge(_nx + _r * 0.72, _nd.y - _r * 0.72);

            var _status = "READY";
            var _status_col = UI_RED;
            switch (_st) {
                case "done":   _status = "PULLED OFF";  _status_col = UI_MOSS;  break;
                case "locked": _status = "LOCKED";      _status_col = UI_SMOKE; break;
                case "soon":   _status = "COMING SOON"; _status_col = UI_SMOKE; break;
            }
            ui_text(_nd.x, _nd.y + 74, levels[i].short, global.font_ui, 2,
                    _on ? UI_BONE : (_playable ? UI_DUST : UI_SMOKE), fa_center, fa_middle, 1);
            ui_text(_nd.x, _nd.y + 98, _status, global.font_ui, 2, _status_col, fa_center, fa_middle, _on ? 1 : 0.8);
        }

        // Details card for the selected job.
        var _lv = levels[sel];
        var _ls = level_state(sel);
        var _cy1 = 488;
        var _cy2 = 712;
        ui_panel(60, _cy1, _gw - 60, _cy2, UI_SOOT, 0.96, (_ls == "open" || _ls == "done") ? UI_RED : UI_ASH);
        ui_text(96, _cy1 + 34, "JOB 0" + string(sel + 1) + "  /  " + _lv.place, global.font_ui, 2, UI_RED, fa_left, fa_middle, 1);
        ui_text(96, _cy1 + 56, _lv.name, global.font_title, 4, UI_BONE, fa_left, fa_top, 1);
        ui_text_wrap(96, _cy1 + 126, _lv.desc, global.font_body, 2, UI_DUST, fa_left, 1, 700);

        // Difficulty pips.
        var _rx = _gw - 96;
        ui_text(_rx, _cy1 + 34, "DIFFICULTY", global.font_ui, 2, UI_DUST, fa_right, fa_middle, 1);
        for (var p = 0; p < 5; p++) {
            var _px = _rx - (4 - p) * 22;
            draw_set_colour((p < _lv.difficulty) ? UI_RED : UI_ASH);
            draw_rectangle(_px - 14, _cy1 + 54, _px, _cy1 + 68, false);
        }
        if (_ls == "done" && sel == 0) {
            ui_text(_rx, _cy1 + 104, "BEST HAUL " + ui_money(global.best_haul), global.font_ui, 2, UI_DUST, fa_right, fa_middle, 1);
        }
        if (_ls == "open" || _ls == "done") {
            var _hint_w = input_badge_width("confirm", 1.2) + 8 + ui_width("START THE JOB", global.font_ui, 2);
            input_draw_hints(_rx - _hint_w * 0.5, _cy2 - 40, [["confirm", "START THE JOB"]], 1.2, UI_BONE, 1);
        } else {
            var _why = (_ls == "soon") ? "THIS BANK IS STILL BEING CASED" : "FINISH THE PREVIOUS JOB FIRST";
            var _shake_a = (denied_timer > 0 && denied_index == sel) ? 1 : 0.7;
            ui_text(_rx, _cy2 - 40, _why, global.font_ui, 2, (_shake_a == 1) ? UI_RED : UI_SMOKE, fa_right, fa_middle, 1);
        }

        // First-time hint, only until the first job has been finished.
        if (global.tips_enabled && global.heists_completed == 0) {
            ui_text(_gw - 84, _rp_y1 + 24, "Pick JOB 01 to start your first robbery.",
                    global.font_body, 2, UI_EMBER, fa_right, fa_middle, 1);
        }

        input_draw_hints(_gw * 0.5, _gh - 34, [["move", "CHOOSE"], ["confirm", "START"], ["back", "BACK"]],
                         1, UI_DUST, 0.9);
        break;
}

// Fade overlay
if (fade > 0) {
    draw_set_alpha(fade);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, _gw, _gh, false);
    draw_set_alpha(1);
}

draw_set_colour(c_white);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
