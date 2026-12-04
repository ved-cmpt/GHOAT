// =====================================================================
//  oGoatScout -> Create
//  Scout goat by the barn door. Opens the level select / heist board.
//  Walk close and press E to pick the next job.
// =====================================================================

game_state_init();

can_talk   = false;
talk_range = 140;

// Same goat art as the player for now. The tint and the cap (see Draw)
// keep the characters easy to tell apart.
image_blend = make_colour_rgb(255, 222, 170);

// --- Speakers ---------------------------------------------------------
speakers = {
    left:  speaker_goat(),
    right: make_speaker("SCOUT", sPortScout, make_colour_rgb(232, 168, 64), snd_voice_scout)
};

// --- Conversation (Dash Lesson) --------------------------------------
// The Scout will not hand out a job until the goat has used the starter
// dash on a training scarecrow outside the barn. The lines are built when
// the conversation starts, so they name the controls the player is using.
build_lines = function() {
    var _dash = input_name("dash");
    var _move = input_using_pad() ? "Push the stick" : "Hold A or D";

    intro_dialogue = [
        { side: "right", text: "Whoa, slow down. Board's *locked* until you prove you can fight.", emo: "smug", emote: "exclaim" },
        { side: "left",  text: "Fight? I'm a goat in a *vest.*", emo: "surprised", emote: "question" },
        { side: "right", text: "A goat with a *dash*. I staked a training scarecrow outside the barn door.", emo: "happy" },
        { side: "right", text: _move + ", then tap *" + _dash + "* to dash through it. *Two* good hits and it's firewood.", emo: "neutral" },
        { side: "left",  text: "And then the board opens?", emo: "neutral" },
        { side: "right", text: "Then the board opens. Go on, make some *straw fly.*", emo: "happy" }
    ];

    reminder_dialogue = [
        { side: "right", text: "That scarecrow is *still standing*. It's right outside the barn door.", emo: "smug", emote: "dots" },
        { side: "right", text: _move + ", tap *" + _dash + "*, and dash through it. *Twice.*", emo: "neutral" },
        { side: "left",  text: "Working on it.", emo: "worried", emote: "sweat" }
    ];

    unlocked_dialogue = [
        { side: "left",  text: "Scarecrow's *down.*", emo: "smug" },
        { side: "right", text: "Look at that. Straw *everywhere.*", emo: "surprised", emote: "exclaim" },
        { side: "right", text: "Board's unlocked. *Five* of Bearington's banks - start with the sleepy one.", emo: "happy" }
    ];
};
build_lines();

/// @desc What the Scout says about the last job, told once ([] if nothing).
news_lines = function() {
    switch (story_news("scout")) {
        case "won":
            return [
                { side: "right", text: "Clean work. The Daily Bleat is calling you *\"the Hay Bandit\".*", emo: "happy", emote: "exclaim" },
                { side: "right", text: "Bearington's hiring more wolves. Expect *sharper eyes* next time.", emo: "worried" },
                { side: "left",  text: "Then let's see what's on the board.", emo: "smug" }
            ];
        case "busted":
            return [
                { side: "right", text: "I heard it on the scanner. They *boxed you in.*", emo: "worried", emote: "sweat" },
                { side: "right", text: "Watch the cones. A *?* means they're curious. A *!* means *run.*", emo: "neutral", emote: "exclaim" },
                { side: "left",  text: "Noted. Show me the board.", emo: "angry" }
            ];
        case "timeout":
            return [
                { side: "right", text: "The *clock's* the one guard nobody can dash past.", emo: "smug" },
                { side: "right", text: "*Vault first*, pocket change second, then straight to the hatch.", emo: "neutral" }
            ];
    }
    return [];
};

start_conversation = function() {
    build_lines();

    // Board already earned.
    if (flag_get("scarecrow_defeated")) {
        if (!flag_get("board_opened")) {
            flag_set("board_opened");
            story_mark_heard("scout");
            dialogue_open(unlocked_dialogue, speakers, open_level_select);
            return;
        }
        var _news = news_lines();
        story_mark_heard("scout");
        if (array_length(_news) > 0) {
            dialogue_open(_news, speakers, open_level_select);
        } else {
            open_level_select();
        }
        return;
    }

    // Tutorial already started but the scarecrow is still up.
    if (flag_get("scarecrow_pending")) {
        dialogue_open(reminder_dialogue, speakers, undefined);
        return;
    }

    // First meeting: explain the dash lesson and put the dummy outside.
    flag_set("scout_met");
    flag_set("scarecrow_pending");
    dialogue_open(intro_dialogue, speakers, announce_scarecrow);
};

/// @desc Called when the intro conversation ends. The scarecrow itself is
///       placed in rm_farm and only appears while the lesson is active.
announce_scarecrow = function() {
    if (!instance_exists(oPlayer)) return;

    var _p = instance_find(oPlayer, 0);
    _p.show_hint("The training scarecrow is outside the barn. DASH through it with "
                 + input_name("dash") + "!", 420);
};

/// @desc Called after dialogue ends to open level select (rm_menu)
open_level_select = function() {
    // Backing out of the board returns to the barn, next to the Scout.
    global.menu_return_room = rm_barn;
    global.menu_return_x    = 880;
    global.menu_return_y    = 608;
    global.menu_open_board  = true;
    room_goto(rm_menu);
};
