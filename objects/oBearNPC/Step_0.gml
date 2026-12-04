// =====================================================================
//  oBearNPC -> Step
// =====================================================================

can_talk = false;

if (leaving) {
    if (game_is_frozen()) exit;
    x -= 3;
    image_alpha -= 0.02;
    if (image_alpha <= 0) instance_destroy();
    exit;
}

// Talk range, focus and the interact key are shared by every NPC; see
// scrInteract. npc_talk_step() stays quiet while the results card is up.
if (npc_talk_step()) {
    start_conversation();
}
