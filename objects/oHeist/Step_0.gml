// =====================================================================
//  oHeist -> Step
// =====================================================================

if (state == "active") {
    // The clock stops while a menu or conversation is open.
    if (global.game_paused || global.dialogue_active) exit;

    time_left--;
    if (time_left <= 0) {
        fail_heist("TIME'S UP!", "The police arrived and took everything but your dignity.", "timeout");
    }

    // Age the floating text.
    for (var i = array_length(popups) - 1; i >= 0; i--) {
        popups[i].life--;
        popups[i].y -= 0.7;
        if (popups[i].life <= 0) array_delete(popups, i, 1);
    }
    exit;
}

// --- Results card -----------------------------------------------------
// A story overlay owns the input while it is open. Do not keep reading the
// results-card keys underneath the wolf report.
if (global.dialogue_active || global.game_paused) exit;

card_timer++;

// Tick while the haul counts up on a winning card.
if (state == "won" && card_timer > 18 && card_timer < 68 && card_timer mod 4 == 0 && loot > 0) {
    sfx(snd_ui_tick, 0.6, 0.1);
}

// A short delay, so a key already being mashed can't skip the card.
if (card_timer > 45) {
    if (input_pressed("confirm")
     || input_pressed("interact")
     || mouse_check_button_pressed(mb_left)) {
        input_consume();
        return_to_farm();
    }
}
