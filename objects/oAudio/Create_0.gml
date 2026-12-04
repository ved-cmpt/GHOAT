// =====================================================================
//  oAudio -> Create
//  Persistent audio controller, created once by game_state_init(). Picks
//  the music for each room (scrAudio does the crossfades), runs the vault
//  alarm, ticks the clock in the last ten seconds and plays the win / lose
//  jingles when a heist ends.
// =====================================================================

audio_init();
