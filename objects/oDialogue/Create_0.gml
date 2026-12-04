// =====================================================================
//  oDialogue -> Create
//  Storybook conversation overlay. Open one with dialogue_open() (in
//  scrDialogue), which fills in `lines`, `speakers` and `on_complete`.
//
//  Each line: { side: "left"/"right", text, emo, emote }
//    emo    portrait expression (neutral, happy, worried, angry,
//           surprised, smug)
//    emote  bubble above the speaker (exclaim, question, heart, sweat,
//           anger, dots)
//    *word* in the text is emphasised (red, wobbling)
//  Speakers: make_speaker(name, portrait, accent colour, voice sound).
// =====================================================================

// --- Data (assigned by dialogue_open) ---------------------------------
lines       = [];
speakers    = {};
on_complete = undefined;

// --- Runtime ----------------------------------------------------------
state        = "opening";   // "opening", "talking", "closing"
open_t       = 0;           // 0 hidden .. 1 fully open (eased when drawn)
line_index   = 0;
active_side  = "left";
glyphs       = [];          // the current line, one entry per character
chars        = 0;           // typewriter position (fractional)
char_speed   = 0.9;         // characters per frame
last_blip    = 0;           // last character that played a voice blip
line_t       = 0;           // frames since the current line began
shake_t      = 0;           // frames of portrait shake left
emote_frame  = -1;          // sEmotes frame for this line, -1 none
emote_t      = 0;           // frames since the emote popped
start_timer  = 1;           // swallow the press that opened the dialogue
emo_of       = { left: 0, right: 0 };   // last expression on each side
spoken       = { left: false, right: false };
anim_t       = 0;

// --- Layout (1366 x 768 GUI) -----------------------------------------
portrait_scale = 4;         // 120 px art shown at exactly 4x, no filtering
left_x   = 260;
right_x  = 1106;
portrait_bottom = 600;
box_x1   = 150;
box_x2   = 1216;
box_y1   = 548;
box_y2   = 722;
text_x   = box_x1 + 34;
text_y   = box_y1 + 40;
text_w   = box_x2 - box_x1 - 90;
body_scale  = 2;            // Kenney Pixel at 2x
body_line_h = 30;


// =====================================================================
//  Text: parse *emphasis* and lay out the line once, when it starts
// =====================================================================

/// @desc Splits a line into positioned glyphs { ch, x, y, emph }.
layout_line = function(_text) {
    ui_init();
    draw_set_font(global.font_body);
    var _out   = [];
    var _words = string_split(_text, " ");
    var _x     = 0;
    var _y     = 0;
    var _space = string_width(" ") * body_scale;
    var _emph  = false;

    for (var w = 0; w < array_length(_words); w++) {
        var _word = _words[w];
        // Split the word into letters and their emphasis, without the *.
        var _letters = [];
        var _flags   = [];
        var _clean   = "";
        for (var c = 1; c <= string_length(_word); c++) {
            var _ch = string_char_at(_word, c);
            if (_ch == "*") {
                _emph = !_emph;
                continue;
            }
            array_push(_letters, _ch);
            array_push(_flags, _emph);
            _clean += _ch;
        }
        var _ww = string_width(_clean) * body_scale;
        if (_x > 0 && _x + _ww > text_w) {
            _x = 0;
            _y += body_line_h;
        }
        // Each letter sits where it would in the whole word, so spacing
        // matches ordinary text exactly.
        for (var k = 0; k < array_length(_letters); k++) {
            var _lx = _x + string_width(string_copy(_clean, 1, k)) * body_scale;
            array_push(_out, { ch: _letters[k], x: _lx, y: _y, emph: _flags[k] });
        }
        _x += _ww;
        array_push(_out, { ch: " ", x: _x, y: _y, emph: false });
        _x += _space;
    }
    return _out;
};

/// @desc Show line _i: reset the typewriter, set the expression, and
///       start the bounce, shake and emote.
show_line = function(_i) {
    var _line = lines[_i];
    line_index  = _i;
    active_side = _line.side;
    glyphs      = layout_line(_line.text);
    chars       = 0;
    last_blip   = 0;
    line_t      = 0;

    var _emo = variable_struct_exists(_line, "emo") ? _line.emo : "neutral";
    emo_of[$ active_side] = emo_index(_emo);
    spoken[$ active_side] = true;
    shake_t = (_emo == "angry" || _emo == "surprised") ? 16 : 0;

    emote_frame = variable_struct_exists(_line, "emote") ? emote_index(_line.emote) : -1;
    emote_t = 0;
    if (emote_frame != -1) sfx(snd_emote_pop, 0.8, 0.05);
};


// =====================================================================
//  Conversation flow
// =====================================================================

start_dialogue = function() {
    if (array_length(lines) <= 0) {
        instance_destroy();
        exit;
    }
    global.dialogue_active = true;
    global.game_paused     = true;
    state       = "opening";
    open_t      = 0;
    start_timer = 1;
    sfx(snd_dlg_open, 0.8, 0);
    show_line(0);
};

/// @desc Starts the slide-out; finish_dialogue() runs when it ends.
end_dialogue = function() {
    if (state == "closing") exit;
    state = "closing";
    sfx(snd_dlg_close, 0.8, 0);
};

/// @desc Called when the slide-out ends. Runs the on_complete callback.
finish_dialogue = function() {
    global.dialogue_active = false;
    global.game_paused     = false;

    // Destroy first. The Destroy event clears the pause, so running the
    // callback before it would leave a menu opened by the callback (the
    // Elder's shop) unpaused, with the goat still walking around behind it.
    var _callback = on_complete;
    instance_destroy();

    if (is_callable(_callback)) {
        _callback();
    }
};

/// @desc First press completes the line, the next one moves on.
advance_line = function() {
    if (chars < array_length(glyphs)) {
        chars = array_length(glyphs);
        exit;
    }
    sfx(snd_dlg_next, 0.7, 0.05);
    if (line_index < array_length(lines) - 1) {
        show_line(line_index + 1);
    } else {
        end_dialogue();
    }
};


// =====================================================================
//  Drawing helpers
// =====================================================================

/// @desc Ease out (0..1 -> 0..1).
ease_out = function(_t) {
    return 1 - (1 - _t) * (1 - _t) * (1 - _t);
};

/// @desc Draws one side's portrait: slide-in, breathing, bounce, shake,
///       and dimmed while the other character talks.
draw_portrait = function(_side) {
    var _spk = speakers[$ _side];
    if (is_undefined(_spk) || !sprite_exists(_spk.portrait)) return;

    var _active = (_side == active_side);
    var _dir    = (_side == "left") ? -1 : 1;
    var _x      = (_side == "left") ? left_x : right_x;
    var _y      = portrait_bottom;
    var _e      = ease_out(clamp(open_t, 0, 1));

    _x += _dir * round((1 - _e) * 420);                   // slide in from the edge
    if (_active) {
        _y += round(sin(anim_t / 24) * 2);                 // breathing
        var _b = max(0, 1 - line_t / 10);                  // hop when a line starts
        _y -= round(sin(_b * pi) * 10);
        if (shake_t > 0) _x += irandom_range(-3, 3);
    } else {
        _y += 14;                                          // the listener sinks back
    }

    var _col = _active ? c_white : make_colour_rgb(110, 104, 118);
    var _filter = gpu_get_texfilter();
    gpu_set_texfilter(false);                              // crisp pixels at 4x
    draw_sprite_ext(_spk.portrait, emo_of[$ _side], _x + 6, _y + 6, portrait_scale, portrait_scale, 0, c_black, 0.35);
    draw_sprite_ext(_spk.portrait, emo_of[$ _side], _x, _y, portrait_scale, portrait_scale, 0, _col, 1);

    // Emote bubble above the active speaker's head, with a pop.
    if (_active && emote_frame != -1 && emote_t < 110) {
        var _p = clamp(emote_t / 8, 0, 1);
        var _pop = (_p < 1) ? (0.6 + 0.6 * sin(_p * pi * 0.5) + 0.2 * sin(_p * pi)) : 1;
        var _ea = (emote_t > 90) ? (110 - emote_t) / 20 : 1;
        var _ex = _x - _dir * 150;
        var _ey = _y - 120 * portrait_scale + 70 + round(sin(anim_t / 10) * 2);
        draw_sprite_ext(sEmotes, emote_frame, _ex, _ey, 3 * _pop, 3 * _pop, 0, c_white, _ea);
    }
    gpu_set_texfilter(_filter);
};
