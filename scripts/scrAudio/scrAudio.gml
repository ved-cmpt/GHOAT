// =====================================================================
//  scrAudio
//  Sound effects and music. Every sound goes through sfx() or
//  music_play(), so the MUSIC and SFX volume settings (on top of the
//  master volume) always apply. oAudio picks the music for each room and
//  handles crossfades, the vault alarm, the timer ticks and the jingles.
//  Sound sources and licences: docs/ASSET_CREDITS.md (tools/build_audio.py).
// =====================================================================

/// @desc Shared audio state. Safe to call more than once.
function audio_init() {
    if (variable_global_exists("audio_state")) return;
    global.audio_state = {
        music_asset: -1,     // the track that should be playing
        music_inst:  -1,     // its sound instance
        music_gain:  -1,     // last gain sent to it
        fading:      [],     // old tracks fading out: { inst, t }
        alarm_inst:  -1,     // the vault alarm loop
        heist_state: "",     // to notice a heist ending (win / lose jingle)
        last_second: -1      // for the final-ten-seconds ticks
    };
}

/// @desc Music or SFX volume from Settings (0..1). _kind: "music" or "sfx".
function audio_volume(_kind) {
    if (!variable_global_exists("settings")) return 1;
    var _key = _kind + "_volume";
    if (variable_struct_exists(global.settings, _key)) return global.settings[$ _key];
    return 1;
}

/// @desc Plays a sound effect with a little random pitch so repeats don't
///       sound mechanical. Returns the sound instance (or -1).
function sfx(_snd, _gain = 1, _pitch_var = 0.05) {
    if (!audio_exists(_snd)) return -1;
    return audio_play_sound(_snd, 50, false, _gain * audio_volume("sfx"), 0,
                            1 + random_range(-_pitch_var, _pitch_var));
}

/// @desc Gain the current music should have right now: quieter while a
///       menu or conversation is open.
function music_target_gain() {
    var _g = audio_volume("music");
    if (global.dialogue_active || global.game_paused) _g *= 0.45;
    return _g;
}

/// @desc Crossfades to a music track (-1 fades the music out).
function music_play(_asset) {
    audio_init();
    var _a = global.audio_state;
    if (_a.music_asset == _asset) return;

    if (_a.music_inst != -1 && audio_is_playing(_a.music_inst)) {
        audio_sound_gain(_a.music_inst, 0, 700);
        array_push(_a.fading, { inst: _a.music_inst, t: 45 });
    }

    _a.music_asset = _asset;
    _a.music_inst  = -1;
    _a.music_gain  = -1;
    if (_asset != -1 && audio_exists(_asset)) {
        _a.music_inst = audio_play_sound(_asset, 100, true, 0);
    }
}

/// @desc Per-frame upkeep: finishes fades and follows the volume settings.
function audio_update() {
    audio_init();
    var _a = global.audio_state;

    for (var i = array_length(_a.fading) - 1; i >= 0; i--) {
        var _f = _a.fading[i];
        _f.t--;
        if (_f.t <= 0) {
            audio_stop_sound(_f.inst);
            array_delete(_a.fading, i, 1);
        }
    }

    if (_a.music_inst != -1) {
        var _target = music_target_gain();
        if (abs(_target - _a.music_gain) > 0.001) {
            // The first update fades the new track in; later ones ease.
            audio_sound_gain(_a.music_inst, _target, (_a.music_gain < 0) ? 900 : 250);
            _a.music_gain = _target;
        }
    }
}
