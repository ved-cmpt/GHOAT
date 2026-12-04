// =====================================================================
//  oGoatElder -> Create
//  Elder goat in the barn. Sells goat gear and farm improvements. He has
//  something to say the first time, and once after each job; otherwise E
//  goes straight to the shop.
// =====================================================================

game_state_init();

can_talk   = false;
talk_range = 130;

// Same goat art as the player for now. The tint and the beard (see Draw)
// keep the characters easy to tell apart.
image_blend = make_colour_rgb(215, 220, 255);

speakers = {
    left:  speaker_goat(),
    right: make_speaker("ELDER", sPortElder, make_colour_rgb(141, 180, 110), snd_voice_elder)
};

/// @desc Lines for this visit, or an empty array to go straight to the shop.
get_lines = function() {
    if (!flag_get("elder_met")) {
        return [
            { side: "right", text: "Welcome back, young one. The barn's been *waiting.*", emo: "happy" },
            { side: "left",  text: "You're the one who handles *upgrades*, right?", emo: "neutral", emote: "question" },
            { side: "right", text: "Aye. Horns, hooves, hide - I can *strengthen* them all.", emo: "smug" },
            { side: "right", text: "But quality costs. Bring me what you've... *found.*", emo: "smug", emote: "dots" },
            { side: "left",  text: "Then let's see what you've got.", emo: "happy" }
        ];
    }
    switch (story_news("elder")) {
        case "won":
            return [
                { side: "right", text: "Ha! The whole town's whispering about a *masked goat.*", emo: "happy", emote: "exclaim" },
                { side: "right", text: "Bearington hired more wolves this morning. They'll be *sharper* now.", emo: "worried" },
                { side: "left",  text: "Then I'll need *sharper gear.*", emo: "smug" }
            ];
        case "busted":
            return [
                { side: "right", text: "The wolves *caught* you, did they? Then they taught you something.", emo: "worried", emote: "sweat" },
                { side: "right", text: "Gear won't make you braver. But a *horn* or two never hurt.", emo: "smug" },
                { side: "left",  text: "Show me what you've got.", emo: "angry" }
            ];
        case "timeout":
            return [
                { side: "right", text: "Ran out of clock? *Speed* is gear too, young one.", emo: "smug", emote: "question" },
                { side: "left",  text: "Then sell me some.", emo: "happy" }
            ];
    }
    return [];
};

start_conversation = function() {
    var _lines = get_lines();
    flag_set("elder_met");
    story_mark_heard("elder");
    if (array_length(_lines) == 0) {
        open_upgrade_menu();
        return;
    }
    dialogue_open(_lines, speakers, open_upgrade_menu);
};

/// @desc Called after dialogue ends to open upgrade menu
open_upgrade_menu = function() {
    // Create persistent upgrade menu instance if not exists
    if (!instance_exists(oUpgradeMenu)) {
        instance_create_depth(0, 0, -15000, oUpgradeMenu);
    }
    var _menu = instance_find(oUpgradeMenu, 0);
    _menu.open_menu();
};
