// =====================================================================
//  oCash -> Step
// =====================================================================

if (game_is_frozen()) exit;

glint_t++;

// --- Collected: play the pop, then remove the pickup --------------------
if (collected) {
    collect_t++;
    for (var i = array_length(sparks) - 1; i >= 0; i--) {
        var _s = sparks[i];
        _s.x += _s.vx;
        _s.y += _s.vy;
        _s.vx *= 0.9;
        _s.vy = _s.vy * 0.9 + 0.08;
        _s.life--;
        if (_s.life <= 0) array_delete(sparks, i, 1);
    }
    if (collect_t >= collect_len && array_length(sparks) == 0) instance_destroy();
    exit;
}

if (!instance_exists(oPlayer)) exit;

var _p = instance_find(oPlayer, 0);

if (abs(_p.x - x) < 44 && abs(_p.y - y) < 52) {
    collect();
}
