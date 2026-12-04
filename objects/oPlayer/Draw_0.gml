// oPlayer -> Draw Event
// Drawn by hand so the goat can flip without changing its collision mask,
// which could otherwise wedge it against a wall. The animation frames carry
// their own bob, so no extra hop offset is applied here.
// Dash after-images, fading red copies behind the goat.
for (var i = 0; i < array_length(trail); i++) {
    var _tr = trail[i];
    draw_sprite_ext(_tr.s, _tr.f, _tr.x, _tr.y, image_xscale * facing, image_yscale, 0,
                    UI_RED, (_tr.life / 10) * 0.35);
}

draw_sprite_ext(sprite_index, image_index, x, y,
                image_xscale * facing, image_yscale, image_angle, image_blend, image_alpha);

// Charge Attack meter
if (charge_timer > 0) {
    var _pct = charge_timer / charge_max;
    var _bx = x - 24;
    var _by = bbox_top - 14;

    draw_set_colour(c_black);
    draw_rectangle(_bx - 1, _by - 1, _bx + 49, _by + 7, false);
    draw_set_colour((_pct >= 1) ? make_colour_rgb(242, 208, 107) : c_white);
    draw_rectangle(_bx, _by, _bx + 48 * _pct, _by + 6, false);
    draw_set_colour(c_white);
}

// Short hints ("Buy HORN THROW from the Elder!") are drawn by oHud in
// screen space, so they can never overlap the characters' name plates.
