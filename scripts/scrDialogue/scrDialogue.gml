// =====================================================================
//  scrDialogue
//  Opening conversations, and remembering how the last job went so every
//  character can react to it.
//
//  Why DEPTH_DIALOGUE exists: GameMaker only draws instances whose depth
//  is between -16000 and 16000. Conversations used to be created at depth
//  -20000, so they ran (freezing the game and eating E presses) but were
//  never drawn. That was the "E TALK does nothing" bug.
// =====================================================================

#macro DEPTH_DIALOGUE -15500   // in front of the shop (-15000), still drawable

/// @desc Starts a conversation. _on_complete may be undefined.
///       Returns the oDialogue instance.
function dialogue_open(_lines, _speakers, _on_complete) {
    var _d = instance_create_depth(0, 0, DEPTH_DIALOGUE, oDialogue);
    _d.lines       = _lines;
    _d.speakers    = _speakers;
    _d.on_complete = _on_complete;
    _d.start_dialogue();
    return _d;
}

/// @desc Records how a job ended ("won", "busted" or "timeout").
function story_record_result(_kind) {
    global.last_result = _kind;
    global.result_id  += 1;
    if (_kind != "won") global.heists_failed += 1;
    save_game();
}

/// @desc The latest job result this character hasn't talked about yet, or
///       "" if there's no news for them. _who: "mama", "elder", "scout", "bear".
function story_news(_who) {
    if (global.result_id <= 0) return "";
    var _heard = global.heard[$ _who];
    if (is_undefined(_heard)) _heard = 0;
    return (_heard < global.result_id) ? global.last_result : "";
}

/// @desc Marks the latest result as talked about by this character.
function story_mark_heard(_who) {
    global.heard[$ _who] = global.result_id;
    save_game();
}

// ---------------------------------------------------------------------
//  Expressions and emotes
//  A line is { side, text, emo, emote }. `emo` picks the portrait frame
//  (sPort* sprites: neutral, happy, worried, angry, surprised, smug) and
//  `emote` pops a bubble above the speaker (exclaim, question, heart,
//  sweat, anger, dots). Words wrapped in *asterisks* are emphasised: red
//  and wobbling. All three are optional.
// ---------------------------------------------------------------------

/// @desc Portrait frame for an expression name.
function emo_index(_emo) {
    switch (_emo) {
        case "happy":     return 1;
        case "worried":   return 2;
        case "angry":     return 3;
        case "surprised": return 4;
        case "smug":      return 5;
    }
    return 0;
}

/// @desc sEmotes frame for an emote name, or -1 for none.
function emote_index(_emote) {
    switch (_emote) {
        case "exclaim":  return 0;
        case "question": return 1;
        case "heart":    return 2;
        case "sweat":    return 3;
        case "anger":    return 4;
        case "dots":     return 5;
    }
    return -1;
}

/// @desc Builds a speaker for one side of a conversation.
function make_speaker(_name, _portrait, _accent, _voice) {
    return { name: _name, portrait: _portrait, tag_border: _accent, voice: _voice };
}

/// @desc The goat's side of every conversation.
function speaker_goat() {
    return make_speaker("GOAT", sPortGoat, make_colour_rgb(200, 52, 58), snd_voice_goat);
}
