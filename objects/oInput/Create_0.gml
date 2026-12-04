// =====================================================================
//  oInput -> Create
//  Persistent input reader, created once by game_state_init(). It polls
//  the keyboard, mouse and gamepad in Begin Step so every other object
//  sees the same input for the whole frame. See scrInput.
// =====================================================================

input_init();
