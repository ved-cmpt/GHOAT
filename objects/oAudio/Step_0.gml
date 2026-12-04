// =====================================================================
//  oAudio -> Step
// =====================================================================

audio_init();
var _a = global.audio_state;

// --- Which music? -------------------------------------------------------
var _want = -1;
var _heist = noone;
if (instance_exists(oHeist)) _heist = instance_find(oHeist, 0);

if (room == rm_menu) {
    _want = mus_menu;
} else if (room == rm_farm || room == rm_barn) {
    _want = mus_farm;
} else if (_heist != noone) {
    if (_heist.state == "active") _want = _heist.vault_looted ? mus_escape : mus_heist;
}
music_play(_want);
audio_update();

// --- Vault alarm: loops from the robbery until the heist ends -------------
var _alarm_on = (_heist != noone && _heist.state == "active" && _heist.vault_looted);
if (_alarm_on && _a.alarm_inst == -1) {
    _a.alarm_inst = audio_play_sound(snd_alarm, 60, true, 0.35 * audio_volume("sfx"));
}
if (!_alarm_on && _a.alarm_inst != -1) {
    audio_stop_sound(_a.alarm_inst);
    _a.alarm_inst = -1;
}
if (_a.alarm_inst != -1) {
    audio_sound_gain(_a.alarm_inst, (game_is_frozen() ? 0.12 : 0.35) * audio_volume("sfx"), 100);
}

// --- Heist clock and the end of a job ------------------------------------
if (_heist != noone) {
    if (_heist.state == "active" && !game_is_frozen()) {
        var _sec = ceil(_heist.time_left / 60);
        if (_sec <= 10 && _sec != _a.last_second && _sec > 0) sfx(snd_ui_tick, 1, 0);
        _a.last_second = _sec;
    }
    if (_a.heist_state == "active" && _heist.state != "active") {
        sfx((_heist.state == "won") ? snd_win : snd_lose, 1, 0);
    }
    _a.heist_state = _heist.state;
} else {
    _a.heist_state = "";
    _a.last_second = -1;
}
