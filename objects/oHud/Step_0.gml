// =====================================================================
//  oHud -> Step
//  Picks the one tutorial tip to show. Tips only ever draw text: they
//  never pause the game or stop the heist clock, and each one is saved as
//  done once the player has done what it asks. Add new flag ids to
//  game_state_defaults() in scrGameState.
// =====================================================================

room_fade = max(room_fade - 0.05, 0);

// Door transition (begin_exit): fade out, then switch rooms.
if (exit_room != noone) {
    exit_fade = min(1, exit_fade + 0.12);
    if (exit_fade >= 1) {
        var _to = exit_room;
        exit_room = noone;
        room_goto(_to);
    }
    exit;
}

if (game_is_frozen() || !instance_exists(oPlayer)) exit;

var _p = instance_find(oPlayer, 0);
if (start_x < 0) start_x = _p.x;

// These count as done even with tips off, so that switching tips on later
// doesn't ask for things the player has already done.
if (abs(_p.x - start_x) > 100) flag_set("tip_move");

var _id    = "";
var _text  = "";
var _timed = false;   // for tips with no clear action: clear after a while

// Control names follow the device in use (keyboard, Xbox or PlayStation).
var _pad      = input_using_pad();
var _dash     = input_name("dash");
var _talk     = input_name("interact");
var _steer    = _pad ? "Push the stick" : "Hold A / D";

if (room == rm_farm) {
    if (flag_get("scarecrow_pending") && !flag_get("scarecrow_defeated")) {
        _id = "tip_scarecrow"; _text = "DASH through the training scarecrow with " + _dash + ". " + _steer + " to steer";
    } else if (flag_get("scarecrow_defeated") && !flag_get("board_opened")) {
        _id = "tip_scarecrow_done"; _text = "Scarecrow down! Head into the barn and talk to the SCOUT";
    } else if (!flag_get("tip_move")) {
        _id = "tip_move"; _text = _pad ? "Walk with the LEFT STICK or the D-PAD" : "Walk with A / D or the LEFT / RIGHT arrow keys";
    } else if (!flag_get("tip_jump")) {
        _id = "tip_jump"; _text = _pad ? "Press " + input_name("jump") + " to jump" : "Press SPACE (or W / UP) to jump";
    } else if (!flag_get("tip_barn")) {
        _id = "tip_barn"; _text = "Follow the yellow arrow right and walk into the barn door";
    } else if (global.heists_completed > 0 && !flag_get("family_met")) {
        _id = "family_met"; _text = "Mama Goat wants a word: stand close and press " + _talk;
    }
} else if (room == rm_barn) {
    flag_set("tip_barn");

    if (flag_get("scarecrow_pending") && !flag_get("scarecrow_defeated")) {
        _id = "tip_scarecrow"; _text = "The training scarecrow is outside the barn. DASH through it with " + _dash;
    } else if (flag_get("scarecrow_defeated") && !flag_get("board_opened")) {
        _id = "tip_scarecrow_done"; _text = "Scarecrow's down! Talk to the SCOUT to unlock the job board";
    } else if (!flag_get("elder_met")) {
        _id = "elder_met"; _text = "The ELDER sells upgrades: stand close and press " + _talk;
    } else if (!flag_get("scout_met")) {
        _id = "scout_met"; _text = "The SCOUT runs the job board: stand close and press " + _talk;
    } else if (global.bank_balance > 0 && !flag_get("tip_spend")) {
        _id = "tip_spend"; _text = "Got cash? The ELDER sells goat gear. Press " + input_name("tab") + " in the shop for farm upgrades";
    }
} else if (instance_exists(oHeist)) {
    var _heist = instance_find(oHeist, 0);

    var _chased = false;
    var _guard_count = instance_number(oWolfCop);
    for (var _g = 0; _g < _guard_count; _g++) {
        var _guard = instance_find(oWolfCop, _g);
        if (!instance_exists(_guard)) continue;
        if (_guard.state == "chase" || _guard.state == "attack") {
            _chased = true;
            break;
        }
    }

    if (_heist.vault_looted && !flag_get("tip_escape")) {
        _id = "tip_escape"; _text = "Got it! Follow the arrows up one flight to the sewer hatch"; _timed = true;
    } else if (_p.y > _heist.config.vault_depth_y && !_heist.vault_looted && !flag_get("tip_vault")) {
        _id = "tip_vault"; _text = "Dash into the big vault door with " + _dash + " to smash it"; _timed = true;
    } else if (_chased && !flag_get("tip_guards")) {
        _id = "tip_guards"; _text = "Guards hurt! Dash into them with " + _dash + ", or run"; _timed = true;
    } else if (!flag_get("tip_dash")) {
        _id = "tip_dash"; _text = _dash + " dashes left or right. " + _steer + " to pick a side";
    } else if (!flag_get("tip_cash")) {
        _id = "tip_cash"; _text = "Grab the money! You only keep it if you escape";
    }
}

if (_id != tip_id) {
    tip_id  = _id;
    tip_age = 0;
} else {
    tip_age++;
}

if (_timed && tip_age > 420) flag_set(_id);

tip_text = global.tips_enabled ? _text : "";

// H / VIEW / SHARE switches tips off (they can go back on in Settings or
// the pause menu).
if (tip_text != "" && input_pressed("hide_tips")) {
    global.tips_enabled = false;
    tip_text = "";
    save_game();
}
