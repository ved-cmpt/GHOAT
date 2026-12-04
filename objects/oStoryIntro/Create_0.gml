// =====================================================================
//  oStoryIntro -> Create
//  The illustrated story intro (about two minutes, skippable). Created by
//  oMenu from STORY on the title screen, and before a New Game. Set
//  `then_action` to "farm" to start the game afterwards, or "title".
//  The story itself is written up in docs/STORY.md.
// =====================================================================

game_state_init();

then_action = "title";

// One entry per frame of sStoryPanels.
panels = [
    { frame: 0, text: "Out past the city limits, the Goat family has worked the same stubborn patch of land for five generations. They were never rich, but the grass was green and the barn was theirs." },
    { frame: 1, text: "Then Mr. Bearington came to town. He bought the bank. Then the land under every farm. Then the council, the newspaper and the police - who all turned out to be wolves." },
    { frame: 2, text: "Every season the rent goes up. This season it tripled. Miss a single payment and the farm becomes Bearington property." },
    { frame: 3, text: "He even dammed the creek to water his private golf course. The grass died. The chickens filed a formal complaint. Nobody answered." },
    { frame: 4, text: "So the youngest goat had an idea. A terrible, wonderful idea: if Bearington's banks are full of everybody's money... maybe some of it should come home." },
    { frame: 5, text: "Every job pays for better gear - a faster dash, a throwing horn - and every dollar left over fixes up the farm. Rob smart. Get out fast. Don't get caught." }
];

index      = 0;      // current panel; array_length(panels) = the end card
t          = 0;      // frames on this panel
chars      = 0;      // typewriter progress
type_speed = 0.7;    // characters per frame
hold_time  = 840;    // frames a finished panel stays before moving on
end_time   = 300;    // frames on the closing title card
fade       = 1;      // black overlay, fades in at the start of each panel
leaving    = false;

/// @desc Moves to the next panel (or the end card).
next_panel = function() {
    sfx(snd_ui_blip, 0.7, 0.05);
    index++;
    t = 0;
    chars = 0;
    fade = 1;
};

/// @desc Ends the intro and hands back to the menu.
finish = function() {
    if (leaving) return;
    leaving = true;
    var _then = then_action;
    with (oMenu) {
        fade = 1;
        if (_then == "farm") {
            begin_fade("farm", noone);
        } else {
            fade_dir = -1;
        }
    }
    instance_destroy();
};
