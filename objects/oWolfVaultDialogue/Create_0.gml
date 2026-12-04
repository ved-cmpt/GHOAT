// =====================================================================
//  oWolfVaultDialogue -> Create
//  Tiny setup object for the post-results story beat. It hands the lines
//  and speaker palettes to oDialogue, so the box looks exactly like the
//  other conversations in the game. The wolf tells Bear he was robbed.
// =====================================================================

game_state_init();

// --- Speakers ---------------------------------------------------------
// Same layout and palette style as the Bear's existing conversation. The
// supplied wolf-head picture sits on the left; Bear keeps his portrait on
// the right.
speakers = {
    left:  make_speaker("WOLF", sPortWolf, make_colour_rgb(110, 130, 170), snd_voice_wolf),
    right: make_speaker("MR. BEARINGTON", sPortBear, make_colour_rgb(200, 52, 58), snd_voice_bear)
};

// --- Conversation -----------------------------------------------------
// The wolf is the one delivering the news: Bear's bank has been robbed.
dialogue = [
    { side: "left",  text: "Boss! Someone just *cleaned out* the bank!", emo: "worried", emote: "sweat" },
    { side: "left",  text: "The vault is empty. You have been *ROBBED.*", emo: "surprised", emote: "exclaim" },
    { side: "right", text: "*Robbed?* By who?!", emo: "surprised", emote: "question" },
    { side: "left",  text: "A goat, Boss. A *GOAT!*", emo: "worried" },
    { side: "right", text: "Find him. Bring back *my money.*", emo: "angry", emote: "anger" }
];

// oDialogue owns the pause, the typewriter, the drawing and the input.
// When it closes, go straight back to the farm.
dialogue_open(dialogue, speakers, function() {
    room_goto(rm_farm);
});

// This object only set the conversation up; oDialogue does the rest.
instance_destroy();
