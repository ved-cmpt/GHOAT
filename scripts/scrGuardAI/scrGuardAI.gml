// =====================================================================
//  scrGuardAI
//  Things guards share: noises the goat makes and radio calls between
//  guards. Each guard's own behaviour is in oWolfCop's Create event.
// =====================================================================

/// @desc A noise at (_x, _y) that guards within _radius can hear. Calm
///       guards turn and come to look; the louder (closer) the noise, the
///       more suspicious they get. Walls muffle it to half range.
function guard_noise(_x, _y, _radius) {
    var _count = instance_number(oWolfCop);
    for (var i = 0; i < _count; i++) {
        var _g = instance_find(oWolfCop, i);
        if (!instance_exists(_g)) continue;

        var _d = point_distance(_x, _y, _g.x, _g.y);
        var _reach = _radius;
        if (collision_line(_x, _y - 16, _g.x, _g.y - 16, oWall, true, true) != noone) {
            _reach *= 0.5;
        }
        if (_d > _reach) continue;

        _g.hear_noise(_x, _y, 0.25 + 0.5 * (1 - _d / max(1, _reach)));
    }
}

/// @desc _caller spotted the goat at (_x, _y) and radios guards within
///       _radius (a little further along the same floor than across
///       floors).
function guard_radio_alert(_caller, _x, _y, _radius) {
    var _count = instance_number(oWolfCop);
    for (var i = 0; i < _count; i++) {
        var _g = instance_find(oWolfCop, i);
        if (!instance_exists(_g) || _g == _caller) continue;

        var _dx = abs(_g.x - _caller.x);
        var _dy = abs(_g.y - _caller.y);
        if (point_distance(0, 0, _dx, _dy * 1.5) > _radius) continue;

        _g.hear_alert(_x, _y);
    }
}

/// @desc How tough the guards are in the current heist: the bank's own
///       level plus one step per job already pulled off (max 3).
function guard_difficulty_level(_bank_level) {
    return clamp(_bank_level + min(global.heists_completed, 3), 0, 5);
}
