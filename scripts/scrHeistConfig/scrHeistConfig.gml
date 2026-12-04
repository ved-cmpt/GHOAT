// =====================================================================
//  scrHeistConfig
//  Everything that makes one bank job different from another, in one
//  place, so oHeist has no hard-coded coordinates (audit B2). To add a
//  bank: build its room, add a `case` here, and point the job board
//  (oMenu.levels) at the room.
//
//  Fields
//    job            job number on the board (1-5)
//    name           shown on the results card
//    time_limit     frames (60 per second)
//    bank_level     base guard difficulty for this bank (0-5); each
//                   completed heist adds one more (scrGuardAI)
//    escalation     extra guards hired after each successful job, in order
//    backup         guard that arrives when the vault is robbed
//    vault_depth_y  below this y the goat is "at the vault" (objective/tips)
//    objectives     text for each stage of the job
//    news_first / news_repeat    newspaper headlines after a win
//    news_busted / news_timeout  ... and after a failed job
// =====================================================================

/// @desc The config for a heist room. Unknown rooms get safe defaults.
function heist_config(_room) {
    var _cfg = {
        job:           1,
        name:          "BANK JOB",
        time_limit:    150 * 60,
        bank_level:    0,
        escalation:    [],
        backup:        undefined,
        vault_depth_y: room_height * 0.75,
        objectives: {
            break_in: "Find a way in",
            descend:  "Find the vault",
            vault:    "Smash the vault door and grab the loot!",
            escape:   "ALARM! Get to the exit!"
        },
        news_first:   "GOAT ROBS BEAR'S BANK. \"MORE WOLVES!\" VOWS OWNER.",
        news_repeat:  "STILL NO LEADS ON GOAT. BEAR BUYS EVEN MORE WOLVES.",
        news_busted:  "WOLVES FOIL BANK BREAK-IN. SUSPECT \"SMELLED OF HAY\".",
        news_timeout: "SIRENS SCARE OFF BANK INTRUDER. VAULT STILL FULL."
    };

    switch (_room) {
        case Room1:
            _cfg.job           = 1;
            _cfg.name          = "THE FIRST HEIST";
            _cfg.time_limit    = 150 * 60;      // 2:30
            _cfg.bank_level    = 0;
            _cfg.escalation    = [
                { x: 1550, y: 1952 },           // security landing
                { x: 1600, y: 3232 },           // vault floor
                { x: 450,  y: 2592 }            // antechamber
            ];
            _cfg.backup        = { x: 350, y: 2592 };  // between the vault stairs and the hatch
            _cfg.vault_depth_y = 2700;
            _cfg.objectives.break_in = "Break in: stand on the glass and dash across it";
            _cfg.objectives.descend  = "Follow the stairs down to the vault";
            _cfg.objectives.vault    = "Smash the vault door and grab the loot!";
            _cfg.objectives.escape   = "ALARM! Run up the stairs to the sewer hatch!";
            break;
    }
    return _cfg;
}
