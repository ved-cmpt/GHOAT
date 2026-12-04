// =====================================================================
//  oFamilyGoat -> Create
//  Mama Goat, on the farm. She reacts to how the last job went (news is
//  told once, see scrDialogue) and to how the stolen money was spent.
//  To add a reaction, add a branch to get_lines().
// =====================================================================

game_state_init();

can_talk   = false;
talk_range = 120;

// Same goat art for now; the tint keeps the characters easy to tell apart.
image_blend = make_colour_rgb(255, 205, 215);

speakers = {
    left:  speaker_goat(),
    right: make_speaker("MAMA GOAT", sPortMama, make_colour_rgb(214, 130, 150), snd_voice_mama)
};

/// @desc Picks a conversation from the player's progress so far.
get_lines = function() {
    // First visit: the rent, the bear, the dead grass.
    if (!flag_get("family_met")) {
        return [
            { side: "right", text: "There you are. The bank sent another letter. The rent's *tripled* - again.", emo: "worried", emote: "sweat" },
            { side: "right", text: "Mr. *Bearington* owns the bank, the land, and the creek he dammed for his golf course.", emo: "angry" },
            { side: "left",  text: "Then I'll find the money, Ma. *Somehow.*", emo: "smug" },
            { side: "right", text: "\"Somehow\" is the part that worries me.", emo: "worried", emote: "dots" }
        ];
    }

    // News from the last job, told once.
    switch (story_news("mama")) {
        case "won":
            return [
                { side: "right", text: "You were out all night and came home with a *sack of money.*", emo: "surprised", emote: "exclaim" },
                { side: "left",  text: "Very successful *bake sale*, Ma.", emo: "smug" },
                { side: "right", text: "The radio says someone robbed Bearington's bank. A goat, they said. *In a mask.*", emo: "worried", emote: "question" },
                { side: "right", text: "...Wash your hooves before supper.", emo: "happy", emote: "heart" }
            ];
        case "busted":
            return [
                { side: "right", text: "Your bandana's torn and your saddlebag is *empty*. What happened?", emo: "surprised", emote: "exclaim" },
                { side: "left",  text: "The bake sale got... *competitive.*", emo: "worried", emote: "sweat" },
                { side: "right", text: "Bearington's wolves were all over the radio. *Promise me* you'll be careful.", emo: "worried" }
            ];
        case "timeout":
            return [
                { side: "right", text: "Back at sunrise with *empty pockets?*", emo: "surprised", emote: "question" },
                { side: "left",  text: "I was so close, Ma. The *clock* beat me.", emo: "worried" },
                { side: "right", text: "Then start earlier or run faster. Your grandmother *never once* ran out of time.", emo: "smug" }
            ];
    }

    // Otherwise, react to what the money bought.
    if (upgrade_owned("paint")) {
        return [
            { side: "right", text: "You *painted the barn!* The neighbours are already talking.", emo: "happy", emote: "heart" },
            { side: "right", text: "GOAT FARM, in letters *bigger than the bank's.*", emo: "smug" },
            { side: "left",  text: "Rebranding, Ma. Very important.", emo: "smug" }
        ];
    }
    if (upgrade_owned("coop")) {
        return [
            { side: "right", text: "The chickens have a home with a *roof!* They've gone quiet out of respect.", emo: "happy", emote: "heart" },
            { side: "left",  text: "I may have overspent on the roof.", emo: "worried", emote: "sweat" }
        ];
    }
    if (upgrade_owned("sprinkler")) {
        return [
            { side: "right", text: "A *sprinkler!* The chickens are confused, but very hydrated.", emo: "happy" },
            { side: "right", text: "I don't know how you afford this, and I've decided *not to ask.*", emo: "smug", emote: "dots" },
            { side: "left",  text: "Bake sales, Ma. *Lots* of bake sales.", emo: "happy" }
        ];
    }
    if (upgrade_owned("fence")) {
        return [
            { side: "right", text: "A *new fence!* It doesn't lean quite so hopefully anymore.", emo: "happy" },
            { side: "left",  text: "Let the bank try to call this place *run-down* now.", emo: "smug" }
        ];
    }
    if (upgrade_owned("grass")) {
        return [
            { side: "right", text: "Look at this grass! It's actually *green!* I cried a little.", emo: "happy", emote: "heart" },
            { side: "right", text: "The chickens have stopped filing complaints.", emo: "smug" },
            { side: "left",  text: "Nothing's too good for this family, Ma.", emo: "happy" }
        ];
    }
    if (spent_on_goat() > 0) {
        return [
            { side: "right", text: "So you bought yourself something *shiny*, and the grass is still dead.", emo: "angry", emote: "anger" },
            { side: "left",  text: "It's an investment, Ma. *In me.*", emo: "smug" },
            { side: "right", text: "The *ELDER* sells farm things too, you know. Just saying.", emo: "smug" }
        ];
    }
    if (global.heists_completed > 0) {
        return [
            { side: "right", text: "All that money, and the grass is still *brown.*", emo: "worried", emote: "dots" },
            { side: "right", text: "Talk to the *ELDER* in the barn. He knows a thing or two about soil.", emo: "neutral" }
        ];
    }
    return [
        { side: "right", text: "The *SCOUT*'s waiting in the barn. Whatever you two are planning...", emo: "worried", emote: "question" },
        { side: "right", text: "...I don't want to know. Just be home for *supper.*", emo: "happy" }
    ];
};

start_conversation = function() {
    var _lines = get_lines();
    flag_set("family_met");
    story_mark_heard("mama");
    dialogue_open(_lines, speakers, undefined);
};
