// =====================================================================
//  scrGameState
//  Shared progress data: bank balance, upgrades, completed heists and
//  the save file. Also a few small helpers used by the HUD and pickups.
// =====================================================================

// Shown on the title screens. Keep in step with the Windows version
// in Game Options (options/windows/options_windows.yy).
#macro GAME_VERSION "v1.0"

/// @desc Creates the shared globals and loads the save. Safe to call from
///       any object: only the first call does anything. Rooms launched
///       directly from the Room Editor still get a valid state this way.
function game_state_init() {
    if (variable_global_exists("game_state_ready")) return;
    global.game_state_ready = true;

    if (!variable_global_exists("game_paused"))     global.game_paused = false;
    if (!variable_global_exists("dialogue_active")) global.dialogue_active = false;

    // True while the heist results card owns the screen.
    global.level_complete = false;

    // Set by the Scout so the menu room opens on the job board, not the title.
    global.menu_open_board = false;

    // Contextual tips can be switched off. A setting, so New Game keeps it.
    global.tips_enabled = true;

    // In a browser the GUI layer follows the canvas, which can be any size.
    // Every screen is laid out for 1366 x 768 (the room views), so pin it.
    if (platform_is_browser()) display_set_gui_size(1366, 768);
    browser_fit_canvas();

    // Pixel fonts and the Night Ledger palette (scrUI).
    ui_init();

    // Keyboard, mouse and gamepad, read once per frame by oInput.
    input_init();
    if (!instance_exists(oInput)) {
        instance_create_depth(0, 0, 0, oInput);
    }

    // Music, the vault alarm and jingles (scrAudio).
    audio_init();
    if (!instance_exists(oAudio)) {
        instance_create_depth(0, 0, 0, oAudio);
    }

    game_state_defaults();
    load_game();
}

/// @desc True when the game runs in a web browser (the HTML5 target).
///       Window management, fullscreen and quitting work differently
///       there: the HTML5 runner has no window_restore(), ignores
///       window_set_fullscreen(), and game_end() leaves a blank page.
function platform_is_browser() {
    return (os_browser != browser_not_a_browser);
}

/// @desc Browser only: makes the game canvas fill the browser window. The
///       HTML5 "Keep aspect ratio" scaling (Game Options) then draws the
///       game as large as fits, centred, with black bars on the other two
///       sides. Resizing the canvas itself, rather than stretching it with
///       CSS, keeps mouse positions correct. Called every frame by oInput;
///       it only does anything when the window size changes.
function browser_fit_canvas() {
    if (!platform_is_browser()) return;

    // The default page puts the canvas inline, so the line it sits on adds
    // a few pixels below it. That makes the page scroll, and browser_width
    // includes the scrollbar, so the canvas ends up slightly too big. An
    // absolutely positioned canvas at the top-left corner takes no space
    // in the page, so nothing overflows.
    static _placed = false;
    if (!_placed) {
        window_set_position(0, 0);
        _placed = true;
    }

    var _bw = browser_width;
    var _bh = browser_height;
    if (_bw <= 0 || _bh <= 0) return;

    if (_bw != window_get_width() || _bh != window_get_height()) {
        // The bars are the window colour. Set it here, not in Game Options,
        // so the Windows build keeps its own.
        window_set_colour(c_black);
        window_set_size(_bw, _bh);
    }
}

/// @desc Sets all progress back to a brand new game.
function game_state_defaults() {
    // Tutorial tips seen and story beats reached. Add new ids here to have
    // them saved automatically.
    global.flags = {
        tip_move: false, tip_jump: false, tip_barn: false, tip_spend: false,
        tip_dash: false, tip_cash: false, tip_guards: false, tip_vault: false, tip_escape: false,
        elder_met: false, scout_met: false, family_met: false, bear_met: false,
        bear_cutscene_seen: false, wolf_report_seen: false,
        // Scout's dash tutorial: the job board stays shut until the
        // training scarecrow outside the barn is knocked down.
        scarecrow_pending: false, scarecrow_defeated: false, board_opened: false
    };

    // --- Progress ---------------------------------------------------------
    global.bank_balance     = 0;
    global.heists_completed = 0;
    global.best_haul        = 0;
    global.jobs_unlocked    = 1;  // how many entries on the job board are open

    // How the last job ended, so the family and crew can react (scrDialogue).
    global.last_result   = "";    // "", "won", "busted" or "timeout"
    global.result_id     = 0;     // goes up by one after every job
    global.heists_failed = 0;
    global.heard = { mama: 0, elder: 0, scout: 0, bear: 0 };

    // --- Upgrades ---------------------------------------------------------
    // tier: 0 = locked, 1 = available, 2 = owned. Buying one unlocks the next.
    global.upgrades = [
        { id: "dash",       name: "DASH STRIKE",   desc: "Dash through guards, doors and glass.",        cost: 0,    sprite: sIconDash,          tier: 2 }, // Starter - owned
        { id: "horn",       name: "HORN THROW",    desc: "Hurl your horn at guards and doors.",          cost: 500,  sprite: sIconHorn,          tier: 1 },
        { id: "doublejump", name: "DOUBLE JUMP",   desc: "Jump again in mid-air.",                       cost: 1200, sprite: sIconDoubleJump,    tier: 0 }
    ];

    // Farm improvements change the farm itself (oSceneDecor). Icons: sIcon*.
    global.farm_upgrades = [
        { id: "grass",     name: "GREENER GRASS", desc: "Lush grass and flowers for the family farm.", cost: 300, sprite: sIconGrass, tier: 1 },
        { id: "fence",     name: "NEW FENCE",     desc: "Rebuild the rotting fence around the pasture.", cost: 450, sprite: sIconFence, tier: 0 },
        { id: "sprinkler", name: "SPRINKLER",     desc: "A real sprinkler. The chickens are stunned.", cost: 700, sprite: sIconSprinkler, tier: 0 },
        { id: "coop",      name: "CHICKEN COOP",  desc: "A proper home for the chickens. They approve.", cost: 900, sprite: sIconCoop, tier: 0 },
        { id: "paint",     name: "FRESH PAINT",   desc: "Paint the barn and hang a proper GOAT FARM sign.", cost: 1500, sprite: sIconPaint, tier: 0 }
    ];
}

/// @desc New Game: wipes progress and saves over the old file. The menu asks
///       for confirmation before calling this.
function game_new() {
    game_state_defaults();
    save_game();
}

/// @desc True if there is anything worth continuing, or losing to New Game.
function game_has_progress() {
    return global.bank_balance > 0 || global.heists_completed > 0
        || spent_on_goat() > 0 || spent_on_farm() > 0;
}

/// @desc Total money spent on the goat's own gear.
function spent_on_goat() {
    var _total = 0;
    for (var i = 0; i < array_length(global.upgrades); i++) {
        if (global.upgrades[i].tier >= 2) _total += global.upgrades[i].cost;
    }
    return _total;
}

/// @desc Total money spent on the family farm.
function spent_on_farm() {
    var _total = 0;
    for (var i = 0; i < array_length(global.farm_upgrades); i++) {
        if (global.farm_upgrades[i].tier >= 2) _total += global.farm_upgrades[i].cost;
    }
    return _total;
}

/// @desc True once a tutorial tip or story beat has happened.
function flag_get(_id) {
    return global.flags[$ _id] == true;
}

/// @desc Marks a tutorial tip or story beat as done, and saves it.
function flag_set(_id) {
    if (flag_get(_id)) return;
    global.flags[$ _id] = true;
    save_game();
}

/// @desc Clears a tutorial tip or story beat. Used when a temporary
///       objective (like the training scarecrow) is finished.
function flag_clear(_id) {
    if (!flag_get(_id)) return;
    global.flags[$ _id] = false;
    save_game();
}

/// @desc Writes all progress. Upgrades keep their original [upgrades]
///       section, so saves from before this system still load.
function save_game() {
    ini_open("goat_upgrades.ini");

    ini_write_real("progress", "bank_balance",     global.bank_balance);
    ini_write_real("progress", "heists_completed", global.heists_completed);
    ini_write_real("progress", "best_haul",        global.best_haul);
    ini_write_real("progress", "jobs_unlocked",    global.jobs_unlocked);
    ini_write_real("settings", "tips_enabled",     global.tips_enabled);

    ini_write_string("story", "last_result",   global.last_result);
    ini_write_real("story",   "result_id",     global.result_id);
    ini_write_real("story",   "heists_failed", global.heists_failed);
    var _heard_ids = variable_struct_get_names(global.heard);
    for (var h = 0; h < array_length(_heard_ids); h++) {
        ini_write_real("heard", _heard_ids[h], global.heard[$ _heard_ids[h]]);
    }

    for (var i = 0; i < array_length(global.upgrades); i++) {
        ini_write_real("upgrades", global.upgrades[i].id, global.upgrades[i].tier);
    }
    for (var i = 0; i < array_length(global.farm_upgrades); i++) {
        ini_write_real("farm", global.farm_upgrades[i].id, global.farm_upgrades[i].tier);
    }

    var _flag_ids = variable_struct_get_names(global.flags);
    for (var i = 0; i < array_length(_flag_ids); i++) {
        ini_write_real("flags", _flag_ids[i], global.flags[$ _flag_ids[i]]);
    }

    ini_close();
}

/// @desc Reads the save. Anything missing keeps its default value.
function load_game() {
    var _had_save = file_exists("goat_upgrades.ini");
    ini_open("goat_upgrades.ini");

    global.bank_balance     = max(0, ini_read_real("progress", "bank_balance",     global.bank_balance));
    global.heists_completed = max(0, ini_read_real("progress", "heists_completed", global.heists_completed));
    global.best_haul        = max(0, ini_read_real("progress", "best_haul",        global.best_haul));
    global.jobs_unlocked    = max(1, ini_read_real("progress", "jobs_unlocked",    global.jobs_unlocked));
    global.tips_enabled     = (ini_read_real("settings", "tips_enabled", global.tips_enabled) > 0);

    global.last_result   = ini_read_string("story", "last_result", global.last_result);
    global.result_id     = max(0, ini_read_real("story", "result_id", global.result_id));
    global.heists_failed = max(0, ini_read_real("story", "heists_failed", global.heists_failed));
    var _heard_ids = variable_struct_get_names(global.heard);
    for (var h = 0; h < array_length(_heard_ids); h++) {
        global.heard[$ _heard_ids[h]] = ini_read_real("heard", _heard_ids[h], 0);
    }

    for (var i = 0; i < array_length(global.upgrades); i++) {
        var _up = global.upgrades[i];
        _up.tier = clamp(ini_read_real("upgrades", _up.id, _up.tier), 0, 2);
    }
    for (var i = 0; i < array_length(global.farm_upgrades); i++) {
        var _farm = global.farm_upgrades[i];
        _farm.tier = clamp(ini_read_real("farm", _farm.id, _farm.tier), 0, 2);
    }

    var _flag_ids = variable_struct_get_names(global.flags);
    for (var i = 0; i < array_length(_flag_ids); i++) {
        global.flags[$ _flag_ids[i]] = (ini_read_real("flags", _flag_ids[i], 0) > 0);
    }

    // Saves from before the Scout's dash tutorial never fought the
    // scarecrow. Don't strand those players behind a brand new gate.
    // A save that already contains the tutorial flags keeps its progress,
    // so quitting halfway through the lesson doesn't skip it.
    var _tutorial_saved = (ini_read_real("flags", "scarecrow_pending", -1) >= 0)
                       || (ini_read_real("flags", "scarecrow_defeated", -1) >= 0);
    if (_had_save && !_tutorial_saved && !flag_get("scarecrow_defeated")
        && (flag_get("scout_met") || global.heists_completed > 0)) {
        global.flags.scarecrow_defeated = true;
        global.flags.board_opened       = true;
    }

    ini_close();
}

/// @desc True if the goat or farm upgrade with this id has been bought.
function upgrade_owned(_id) {
    for (var i = 0; i < array_length(global.upgrades); i++) {
        if (global.upgrades[i].id == _id) return (global.upgrades[i].tier >= 2);
    }
    for (var i = 0; i < array_length(global.farm_upgrades); i++) {
        if (global.farm_upgrades[i].id == _id) return (global.farm_upgrades[i].tier >= 2);
    }
    return false;
}

/// @desc True while a menu, conversation or results card owns the screen.
function game_is_frozen() {
    return global.game_paused || global.dialogue_active || global.level_complete;
}

/// @desc Formats a frame count as M:SS.
function frames_to_clock(_frames) {
    var _total = ceil(max(_frames, 0) / 60);
    var _mins  = floor(_total / 60);
    var _secs  = _total mod 60;
    return string(_mins) + ":" + ((_secs < 10) ? "0" : "") + string(_secs);
}

/// @desc Label text in the UI pixel font, vertically centred on _y.
///       `_scale` uses the old built-in-font sizes (1.0 - 3.6) and is
///       mapped to the nearest whole pixel-font scale so text stays crisp.
function gui_text(_x, _y, _str, _scale, _col, _halign, _alpha) {
    ui_text(_x, _y, _str, global.font_ui, max(2, round(_scale * 1.8)), _col, _halign, fa_middle, _alpha);
}
