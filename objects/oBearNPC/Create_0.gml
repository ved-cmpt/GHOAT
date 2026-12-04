// =====================================================================
//  oBearNPC -> Create
//  Mr. Bear, the bank's owner. oHeist brings Bear in when the vault is
//  robbed, so the villain gets to gloat before storming off. If placed in a
//  room by hand, walk close and press E instead.
// =====================================================================

game_state_init();

// This object can be run directly from the Room Editor, before the
// persistent pause controller has had a chance to create the globals.
if (!variable_global_exists("game_paused"))     global.game_paused = false;
if (!variable_global_exists("dialogue_active")) global.dialogue_active = false;

can_talk   = false;
talk_range = 180;
leaving    = false;   // storms off after the conversation

// --- Speakers ---------------------------------------------------------
// Each side owns its portrait, name and bubble palette. Add or edit
// entries here to change the look of the conversation.
speakers = {
    left:  speaker_goat(),
    right: make_speaker("MR. BEARINGTON", sPortBear, make_colour_rgb(200, 52, 58), snd_voice_bear)
};

// --- Conversation -----------------------------------------------------
/// @desc Bear's lines depend on how the goat's last job went.
get_lines = function() {
    if (!flag_get("bear_met")) {
        return [
            { side: "right", text: "Halt, goat. That's an *awful lot of cash* for a farm boy.", emo: "smug" },
            { side: "left",  text: "It was a very successful *bake sale.*", emo: "smug" },
            { side: "right", text: "A bake sale. Inside *MY* vault.", emo: "angry", emote: "anger" },
            { side: "right", text: "Goat... when I *catch* you, Goat...", emo: "angry", emote: "dots" },
            { side: "left",  text: "You'll have to *catch me first!*", emo: "happy" }
        ];
    }
    switch (story_news("bear")) {
        case "busted":
        case "timeout":
            return [
                { side: "right", text: "My wolves tell me you left in a hurry. *Without my money.*", emo: "smug" },
                { side: "left",  text: "I'll be *back* for it.", emo: "angry" },
                { side: "right", text: "And I'll have *twice* the wolves waiting. *GUARDS!*", emo: "angry", emote: "anger" }
            ];
    }
    return [
        { side: "right", text: "*YOU AGAIN?!* I bought more wolves! Do you know what wolves *COST?*", emo: "angry", emote: "anger" },
        { side: "left",  text: "Roughly? I've seen your *vault.*", emo: "smug" },
        { side: "right", text: "*GUARDS!*", emo: "surprised", emote: "exclaim" }
    ];
};

start_conversation = function() {
    var _lines = get_lines();
    flag_set("bear_met");
    story_mark_heard("bear");
    dialogue_open(_lines, speakers, on_talk_done);
};

on_talk_done = function() {
    leaving = true;
};
