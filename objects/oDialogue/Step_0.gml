// =====================================================================
//  oDialogue -> Step
// =====================================================================

anim_t++;
line_t++;
emote_t++;
if (shake_t > 0) shake_t--;

// --- Slide in / out ----------------------------------------------------
if (state == "opening") {
    open_t = min(1, open_t + 1 / 14);
    if (open_t >= 1) state = "talking";
} else if (state == "closing") {
    open_t = max(0, open_t - 1 / 10);
    if (open_t <= 0) finish_dialogue();
    exit;
}

// Swallow the E press that opened the conversation.
if (start_timer > 0) {
    start_timer--;
    exit;
}

// --- Typewriter, with the speaker's voice ---------------------------------
var _total = array_length(glyphs);
if (chars < _total) {
    chars = min(chars + char_speed, _total);
    var _shown = floor(chars);
    // A blip every second visible letter (not on spaces).
    if (_shown >= last_blip + 2) {
        last_blip = _shown;
        var _g = glyphs[max(0, _shown - 1)];
        var _spk = speakers[$ active_side];
        if (_g.ch != " " && !is_undefined(_spk) && variable_struct_exists(_spk, "voice")) {
            sfx(_spk.voice, 0.55, 0.08);
        }
    }
}

// --- Input ------------------------------------------------------------
if (input_pressed("back")) {
    // Eat the press, so the same ESC / B can't open the pause menu.
    input_consume();
    end_dialogue();
    exit;
}

if (input_pressed("interact") || input_pressed("confirm") || mouse_check_button_pressed(mb_left)) {
    input_consume();
    advance_line();
}
