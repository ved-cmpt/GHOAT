// =====================================================================
//  oSceneDecor -> Step
// =====================================================================

if (game_is_frozen() || role != "back") exit;

// Dust drifts upward and wraps around the visible area.
var _vx = 0;
var _vy = 0;
if (view_enabled && view_camera[0] != -1) {
    _vx = camera_get_view_x(view_camera[0]);
    _vy = camera_get_view_y(view_camera[0]);
}
for (var i = 0; i < array_length(motes); i++) {
    var _m = motes[i];
    _m.ph += 1;
    _m.x += _m.vx + sin(_m.ph / 70) * 0.15;
    _m.y += _m.vy;
    if (_m.y < _vy - 10) _m.y = _vy + 770;
    if (_m.y > _vy + 780) _m.y = _vy - 5;
    if (_m.x < _vx - 10) _m.x = _vx + 1370;
    if (_m.x > _vx + 1380) _m.x = _vx - 5;
}

for (var b = 0; b < array_length(fireflies); b++) {
    fireflies[b].t += fireflies[b].sp;
}

// Chimney smoke on the farm.
if (room == rm_farm) {
    smoke_timer--;
    if (smoke_timer <= 0) {
        smoke_timer = 14;
        array_push(smoke, { x: 496 + random_range(-3, 3), y: 256, r: 5, life: 160 });
    }
    for (var s = array_length(smoke) - 1; s >= 0; s--) {
        var _p = smoke[s];
        _p.x += 0.35 + sin(_p.life / 20) * 0.15;
        _p.y -= 0.45;
        _p.r += 0.06;
        _p.life--;
        if (_p.life <= 0) array_delete(smoke, s, 1);
    }
}
