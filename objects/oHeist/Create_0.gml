// =====================================================================
//  oHeist -> Create
//  Runs one bank job: timer, loot for this run, objective, success and
//  failure, and the results card. Place one in each heist room. Because
//  it is not persistent, restarting or quitting the level throws away the
//  loot, which is only added to the bank in finish_heist().
// =====================================================================

game_state_init();
global.level_complete = false;

// Per-bank settings: time limit, guard hires, objectives (scrHeistConfig).
config       = heist_config(room);

state        = "active";   // "active", "won" or "failed"
time_limit   = config.time_limit;
time_left    = time_limit;
loot         = 0;
vault_looted = false;

// Results card
card_title = "";
card_line  = "";
card_news  = "";
fail_kind  = "";          // "busted" or "timeout" after a failed job
card_timer = 0;

// --- Escalating security ----------------------------------------------
// Bear buys more wolves after every successful job. Job 01 played for the
// first time has none of this. Guards in the room already exist here,
// because this object comes after them in the room's creation order.
security_level = min(global.heists_completed, array_length(config.escalation));
for (var _e = 0; _e < security_level; _e++) {
    var _spot = config.escalation[_e];
    instance_create_depth(_spot.x, _spot.y, 110, oWolfCop);
}

// Scale every guard's senses, speed, memory and search time for this run
// (scrGuardAI). Looping over ids keeps the level in its own scope instead
// of using an outer local inside a `with` block.
guard_level = guard_difficulty_level(config.bank_level);
var _guard_count = instance_number(oWolfCop);
for (var _i = 0; _i < _guard_count; _i++) {
    var _guard = instance_find(oWolfCop, _i);
    if (!instance_exists(_guard)) continue;
    _guard.apply_difficulty(guard_level);
}

// Floating world-space text such as "+$50".
popups = [];

/// @desc Adds floating text at a world position.
add_popup = function(_text, _x, _y, _col) {
    array_push(popups, { text: _text, x: _x, y: _y, col: _col, life: 60 });
};

/// @desc Adds money to this run's loot.
add_loot = function(_amount, _x, _y) {
    if (state != "active") return;
    loot += _amount;
    flag_set("tip_cash");
    add_popup("+" + ui_money(_amount), _x, _y - 30, (_amount >= 250) ? UI_EMBER : UI_BONE);
};

/// @desc The vault has been robbed: open the exit and send in backup.
///       The wolf report waits until the results card has been dismissed.
on_vault_looted = function() {
    if (vault_looted) return;
    vault_looted = true;

    // A backup guard arrives (in Job 01: the antechamber, between the
    // vault stairs and the sewer hatch).
    var _backup = noone;
    if (is_struct(config.backup)) {
        _backup = instance_create_depth(config.backup.x, config.backup.y, 110, oWolfCop);
        _backup.apply_difficulty(guard_level + 1);
    }

    // The alarm is loud: the backup heads for the goat, and every guard in
    // earshot comes to look.
    if (instance_exists(oPlayer)) {
        var _p = instance_find(oPlayer, 0);
        if (_backup != noone) _backup.hear_alert(_p.x, _p.y);
        guard_noise(_p.x, _p.y, 900);
    }
};

/// @desc Successful escape. The only place stolen money reaches the bank.
finish_heist = function() {
    if (state != "active" || !vault_looted) return;
    state = "won";

    global.bank_balance     += loot;
    global.heists_completed += 1;
    global.best_haul         = max(global.best_haul, loot);
    global.jobs_unlocked     = max(global.jobs_unlocked, config.job + 1);
    story_record_result("won");

    card_title = "CLEAN GETAWAY!";
    card_line  = "The sewer smells awful. The money smells great.";
    card_news  = "THE DAILY BLEAT: "
               + ((global.heists_completed == 1) ? config.news_first : config.news_repeat);
    global.level_complete = true;
};

/// @desc Caught or out of time. This run's loot is lost.
fail_heist = function(_title, _line, _kind = "busted") {
    if (state != "active") return;
    state = "failed";
    fail_kind = _kind;
    story_record_result(_kind);

    card_title = _title;
    card_line  = _line;
    card_news  = "THE DAILY BLEAT: " + ((_kind == "timeout") ? config.news_timeout : config.news_busted);
    global.level_complete = true;
};

return_to_farm = function() {
    global.level_complete = false;
    global.spawn_x = -1;
    global.spawn_y = -1;

    // The wolf's report plays once, after the first results card. The
    // setup object hands the lines to oDialogue, so the box matches every
    // other conversation. The old Bear's Office animation is not used.
    if (state == "won" && !flag_get("wolf_report_seen")) {
        if (!instance_exists(oWolfVaultDialogue)) {
            flag_set("wolf_report_seen");
            instance_create_depth(0, 0, DEPTH_DIALOGUE, oWolfVaultDialogue);
        }
        return;
    }

    room_goto(rm_farm);
};

/// @desc The current objective, based on how far the player has got.
get_objective = function(_player) {
    if (vault_looted)                      return config.objectives.escape;
    if (instance_exists(oSkylight))        return config.objectives.break_in + " with " + input_name("dash");
    if (_player.y > config.vault_depth_y)  return config.objectives.vault;
    return config.objectives.descend;
};
