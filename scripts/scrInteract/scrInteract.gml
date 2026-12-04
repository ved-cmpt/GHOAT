// =====================================================================
//  scrInteract
//  Talk prompts shared by every character the goat can speak to. Each NPC
//  sets `talk_range` in Create, calls npc_talk_step() in Step and
//  npc_draw_tag() in Draw. Only the nearest character in range answers,
//  so two prompts can never fight over one key press.
// =====================================================================

/// @desc Every object the goat can talk to.
function npc_talk_objects() {
    return [oFamilyGoat, oGoatElder, oGoatScout, oBearNPC];
}

/// @desc True if the player stands close enough to _npc, on the same floor.
function npc_in_talk_range(_npc, _p) {
    if (abs(_p.bbox_bottom - _npc.bbox_bottom) > 64) return false;
    return (abs(_p.x - _npc.x) < _npc.talk_range);
}

/// @desc The nearest character the player can talk to right now, or noone.
function npc_talk_focus() {
    if (!instance_exists(oPlayer)) return noone;

    var _p      = instance_find(oPlayer, 0);
    var _best   = noone;
    var _best_d = 1000000;
    var _types  = npc_talk_objects();

    for (var t = 0; t < array_length(_types); t++) {
        var _count = instance_number(_types[t]);
        for (var i = 0; i < _count; i++) {
            var _npc = instance_find(_types[t], i);
            if (!variable_instance_exists(_npc, "talk_range")) continue;
            if (variable_instance_exists(_npc, "leaving") && _npc.leaving) continue;
            if (!npc_in_talk_range(_npc, _p)) continue;

            var _d = abs(_p.x - _npc.x);
            if (_d < _best_d) {
                _best_d = _d;
                _best   = _npc;
            }
        }
    }
    return _best;
}

/// @desc Call from an NPC's Step event. Updates `can_talk` and returns true
///       on the frame the player asks to talk.
function npc_talk_step() {
    can_talk = false;
    if (game_is_frozen() || !instance_exists(oPlayer)) return false;

    can_talk = (npc_talk_focus() == id);
    if (can_talk && input_pressed("interact")) {
        input_consume();
        return true;
    }
    return false;
}

/// @desc Draws the character's name plate and, when the goat is nearby,
///       the talk prompt above it. World space; call from an NPC's Draw.
///       _role is a short job title ("" for none), _verb the prompt word.
function npc_draw_tag(_name, _role, _role_col, _verb, _alert = false) {
    ui_init();
    var _ink   = UI_INK;
    var _bone  = UI_BONE;
    var _red   = UI_RED;

    // --- Name plate --------------------------------------------------
    var _y      = bbox_top - 16;
    var _name_w = ui_width(_name, global.font_ui, 2);
    var _role_w = (_role != "") ? ui_width(_role, global.font_ui, 2) : 0;
    var _gap    = (_role != "") ? 10 : 0;
    var _w      = _name_w + _gap + _role_w + 16;
    var _x1     = round(x - _w * 0.5);

    draw_set_alpha(0.78);
    draw_set_colour(_ink);
    draw_rectangle(_x1, _y - 10, _x1 + _w, _y + 10, false);
    draw_set_alpha(1);

    // _alert: something new is waiting here (the job board). The plate
    // pulses in red instead of a floating marker that would cover the
    // scenery behind the character.
    if (_alert && !can_talk) {
        var _pa = 0.45 + 0.45 * sin(current_time / 180);
        draw_set_alpha(_pa);
        draw_set_colour(_red);
        draw_rectangle(_x1 - 2, _y - 12, _x1 + _w + 2, _y + 12, true);
        draw_rectangle(_x1 - 3, _y - 13, _x1 + _w + 3, _y + 13, true);
        draw_set_alpha(1);
    }

    ui_text(_x1 + 8, _y, _name, global.font_ui, 2, _bone, fa_left, fa_middle, 1);
    if (_role != "") {
        ui_text(_x1 + 8 + _name_w + _gap, _y, _role, global.font_ui, 2, _role_col, fa_left, fa_middle, 1);
    }

    // --- Talk prompt ---------------------------------------------------
    // Faint while the goat is on its way, solid once E (or Y / TRIANGLE)
    // will actually work. Hidden while a menu or conversation is open.
    if (!game_is_frozen() && instance_exists(oPlayer)) {
        var _p    = instance_find(oPlayer, 0);
        var _near = (abs(_p.x - x) < 420) && (abs(_p.bbox_bottom - bbox_bottom) < 64);

        if (can_talk || _near) {
            var _a   = can_talk ? 1 : 0.45;
            var _bob = can_talk ? sin(current_time / 300) * 3 : 0;
            var _py  = _y - 46 + _bob;    // clear of the name plate below

            var _bw  = input_badge_width("interact", 1);
            var _pw  = 10 + _bw + 8 + ui_width(_verb, global.font_ui, 2) + 12;
            var _px1 = round(x - _pw * 0.5);

            draw_set_alpha(0.85 * _a);
            draw_set_colour(_ink);
            draw_rectangle(_px1, _py - 15, _px1 + _pw, _py + 15, false);
            draw_triangle(x - 7, _py + 15, x + 7, _py + 15, x, _py + 22, false);
            if (can_talk) {
                draw_set_alpha(1);
                draw_set_colour(_red);
                draw_rectangle(_px1, _py + 13, _px1 + _pw, _py + 15, false);
            }

            input_draw_badge(_px1 + 10, _py, "interact", 1, _a);

            ui_text(_px1 + 10 + _bw + 8, _py, _verb, global.font_ui, 2, _bone, fa_left, fa_middle, _a);
        }
    }

    draw_set_alpha(1);
    draw_set_colour(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
