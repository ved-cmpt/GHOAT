// =====================================================================
//  oCash -> Create
//  Money pickup. Goes into the current heist's loot, not the bank: it is
//  only banked when the goat escapes. Children (oGoldBar, oVaultLoot)
//  change `value` and `kind` after calling event_inherited().
//
//  Pickups float, glow and glint so they read from across a room. On
//  collection they pop upwards, burst into sparkles and fade, while the
//  heist adds the "+$" popup.
// =====================================================================

game_state_init();

value     = 50;
kind      = "cash";   // "cash", "gold" or "vault"
collected = false;

collect_t   = 0;      // frames since collection (the pop animation)
collect_len = 22;
glint_t     = irandom(120);   // each pickup glints on its own rhythm
sparks      = [];     // burst particles: { x, y, vx, vy, life }

collect = function() {
    if (collected) return;
    collected = true;
    collect_t = 0;
    switch (kind) {
        case "cash":  sfx(snd_cash, 0.9, 0.1); break;
        case "gold":  sfx(snd_gold, 1, 0.08);  break;
        case "vault": sfx(snd_vault, 1, 0); screen_shake(5); break;
    }

    if (instance_exists(oHeist)) {
        var _heist = instance_find(oHeist, 0);
        _heist.add_loot(value, x, y);
        if (kind == "vault") _heist.on_vault_looted();
    }

    // Sparkle burst, bigger for gold and the vault sack.
    var _n = (kind == "cash") ? 8 : 14;
    for (var i = 0; i < _n; i++) {
        var _a = i * 360 / _n + random(20);
        var _s = random_range(2, 4.5) * ((kind == "vault") ? 1.5 : 1);
        array_push(sparks, { x: x, y: y, vx: lengthdir_x(_s, _a), vy: lengthdir_y(_s, _a) - 1, life: irandom_range(14, 22) });
    }
};
