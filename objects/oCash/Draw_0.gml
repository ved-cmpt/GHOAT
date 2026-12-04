// =====================================================================
//  oCash -> Draw
//  Uses the sprite attached to the object (sCash, sGoldBar or sVaultLoot).
// =====================================================================

var _bob = sin((current_time + x * 7) / 260) * 3;
var _yy  = y + _bob;
var _warm = (kind == "cash") ? make_colour_rgb(150, 220, 140) : make_colour_rgb(255, 214, 120);

if (!collected) {
    // Soft glow so the money reads against dark walls.
    var _r = (kind == "vault") ? 56 : ((kind == "gold") ? 30 : 24);
    gpu_set_blendmode(bm_add);
    draw_set_colour(_warm);
    draw_set_alpha(0.10 + 0.05 * sin(current_time / 300 + x));
    draw_circle(x, _yy, _r, false);
    draw_set_alpha(0.08);
    draw_circle(x, _yy, _r * 0.6, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);

    // A little shadow on the floor below.
    draw_set_alpha(0.25);
    draw_set_colour(c_black);
    draw_ellipse(x - 14, y + 18 - 3, x + 14, y + 18 + 3, false);
    draw_set_alpha(1);

    draw_sprite(sprite_index, 0, x, _yy);

    // A glint: a four-point star that flashes now and then.
    var _g = glint_t mod 120;
    if (_g < 16) {
        var _gs = sin(_g / 16 * pi) * ((kind == "vault") ? 9 : 6);
        var _gx = x + sprite_get_width(sprite_index) * 0.25;
        var _gy = _yy - sprite_get_height(sprite_index) * 0.25;
        draw_set_colour(c_white);
        draw_line_width(_gx - _gs, _gy, _gx + _gs, _gy, 2);
        draw_line_width(_gx, _gy - _gs, _gx, _gy + _gs, 2);
    }
} else {
    // Pop up, grow and fade.
    var _k = min(1, collect_t / collect_len);
    var _sc = 1 + 0.5 * _k;
    draw_sprite_ext(sprite_index, 0, x, _yy - 40 * _k, _sc, _sc, 0, c_white, 1 - _k);

    // Ring flash.
    draw_set_alpha(0.6 * (1 - _k));
    draw_set_colour(_warm);
    draw_circle(x, _yy, 10 + 34 * _k, true);
    draw_circle(x, _yy, 11 + 34 * _k, true);
    draw_set_alpha(1);

    // Sparks.
    gpu_set_blendmode(bm_add);
    for (var i = 0; i < array_length(sparks); i++) {
        var _s = sparks[i];
        draw_set_alpha(min(1, _s.life / 10));
        draw_set_colour((i mod 3 == 0) ? c_white : _warm);
        draw_rectangle(_s.x - 1, _s.y - 1, _s.x + 1, _s.y + 1, false);
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}

// Reset draw state for the next object.
draw_set_colour(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
