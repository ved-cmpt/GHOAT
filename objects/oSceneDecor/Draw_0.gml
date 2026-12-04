// =====================================================================
//  oSceneDecor -> Draw
// =====================================================================

var _t = current_time / 1000;

if (room == rm_farm) {
    var _cx = cam_x();
    var _cy = cam_y();
    if (role == "back") {
        // Sky stays with the camera; far layers drift slower than the farm.
        draw_sprite(sFarmSky, 0, _cx, _cy);
        draw_sprite(sFarmFar, 0, _cx * (1 - 0.15), 0);
        draw_sprite(sFarmMid, 0, _cx * (1 - 0.45), 0);

        // The farm itself. Each improvement swaps in its "after" frame.
        draw_sprite(sFarmMain,    0, 0, 0);
        draw_sprite(sFarmBarnV,   upgrade_frame("paint"), 0, 0);
        draw_sprite(sFarmCoopV,   upgrade_frame("coop"),  0, 0);
        draw_sprite(sFarmFenceV,  upgrade_frame("fence"), 0, 0);
        draw_sprite(sFarmGroundV, upgrade_frame("grass"), 0, 0);
        draw_sprite(sFarmProps,   0, 0, 0);

        // Sprinkler in the kitchen garden, spraying.
        if (upgrade_owned("sprinkler")) {
            var _sx = 752;
            var _sy = 640;
            draw_set_colour(make_colour_rgb(96, 98, 108));
            draw_rectangle(_sx - 2, _sy - 26, _sx + 2, _sy, false);
            draw_rectangle(_sx - 8, _sy - 30, _sx + 8, _sy - 25, false);
            draw_set_colour(make_colour_rgb(160, 205, 225));
            for (var d = 0; d < 18; d++) {
                var _side = (d mod 2 == 0) ? 1 : -1;
                var _tt   = ((current_time / 900) + d / 18) mod 1;
                draw_rectangle(_sx + _side * _tt * 110, _sy - 30 - 40 * sin(_tt * pi) + _tt * 30,
                               _sx + _side * _tt * 110 + 2, _sy - 28 - 40 * sin(_tt * pi) + _tt * 30, false);
            }
        }

        // Warm windows, the porch, the barn door and the lantern.
        var _warm = make_colour_rgb(255, 170, 90);
        var _flick = 0.015 * sin(_t * 6);
        light_pool(254, 446, 34, _warm, 0.12 + _flick);
        light_pool(350, 446, 34, _warm, 0.12 + _flick);
        light_pool(254, 572, 40, _warm, 0.14 + _flick);
        light_pool(510, 572, 40, _warm, 0.14 + _flick);
        light_pool(388, 566, 30, _warm, 0.10);
        light_pool(1440, 590, 70, _warm, 0.12 + _flick);
        light_pool(1374, 572, 46, _warm, 0.16 + 0.04 * sin(_t * 3));
        if (upgrade_owned("coop")) light_pool(902, 566, 26, _warm, 0.12);

        // Chimney smoke.
        for (var s = 0; s < array_length(smoke); s++) {
            var _p = smoke[s];
            draw_set_alpha(min(1, _p.life / 60) * 0.35);
            draw_set_colour(make_colour_rgb(120, 96, 110));
            draw_circle(_p.x, _p.y, _p.r, false);
        }
        draw_set_alpha(1);
    } else {
        draw_sprite(sFarmFront, 0, 0, 0);

        // Fireflies drifting above the grass.
        gpu_set_blendmode(bm_add);
        for (var f = 0; f < array_length(fireflies); f++) {
            var _ff = fireflies[f];
            var _fx = _ff.x + sin(_ff.t / 60) * 30;
            var _fy = _ff.y + sin(_ff.t / 37) * 14;
            var _glow = 0.5 + 0.5 * sin(_ff.t / 18);
            draw_set_alpha(0.25 * _glow);
            draw_set_colour(make_colour_rgb(250, 220, 120));
            draw_circle(_fx, _fy, 5, false);
            draw_set_alpha(0.9 * _glow);
            draw_rectangle(_fx - 1, _fy - 1, _fx, _fy, false);
        }
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1);
    }
} else if (room == rm_barn) {
    if (role == "back") {
        draw_sprite(sBarnInterior, 0, 0, 0);
        draw_sprite(sBarnProps, 0, 0, 0);

        // Cool dusk light from the window and the door, warm lantern pools.
        light_shaft(1046, 1262, 200, 820, 1150, 640, make_colour_rgb(150, 110, 130), 0.07);
        light_shaft(0, 114, 384, 130, 470, 640, make_colour_rgb(200, 140, 120), 0.06);
        var _flick = 0.02 * sin(_t * 7) + 0.015 * sin(_t * 13);
        light_pool(720, 234, 160, make_colour_rgb(255, 170, 90), 0.12 + _flick);
        light_pool(260, 312, 110, make_colour_rgb(255, 170, 90), 0.11 - _flick);
        light_pool(820, 272, 120, make_colour_rgb(255, 170, 90), 0.11 + _flick);
        light_pool(960, 310, 90, make_colour_rgb(255, 190, 120), 0.06);   // on the corkboard

        // Dust motes catching the light.
        draw_set_colour(make_colour_rgb(255, 230, 190));
        for (var i = 0; i < array_length(motes); i++) {
            var _m = motes[i];
            draw_set_alpha(0.25 + 0.25 * sin(_m.ph / 30));
            draw_rectangle(_m.x, _m.y, _m.x + 1, _m.y + 1, false);
        }
        draw_set_alpha(1);
    } else {
        draw_sprite(sBarnFront, 0, 0, 0);
    }
} else if (room == Room1) {
    if (role == "back") {
        // A lighting pass over the painted bank: dim the walls a touch,
        // then add warm and cool light where the fixtures are.
        var _cx = 0;
        var _cy = 0;
        var _cw = room_width;
        var _ch = room_height;
        if (view_enabled && view_camera[0] != -1) {
            _cx = camera_get_view_x(view_camera[0]);
            _cy = camera_get_view_y(view_camera[0]);
            _cw = camera_get_view_width(view_camera[0]);
            _ch = camera_get_view_height(view_camera[0]);
        }
        draw_set_alpha(0.22);
        draw_set_colour(make_colour_rgb(12, 10, 18));
        draw_rectangle(_cx, _cy, _cx + _cw, _cy + _ch, false);
        draw_set_alpha(1);

        var _warm = make_colour_rgb(255, 180, 100);
        for (var l = 0; l < 4; l++) {
            light_pool(1338, 944 + l * 640, 130, _warm, 0.10 + 0.02 * sin(_t * 2 + l));
        }
        light_shaft(330, 470, 740, 280, 540, 1344, make_colour_rgb(150, 170, 200), 0.06);  // moonlight
        light_pool(1650, 1900, 170, make_colour_rgb(90, 170, 160), 0.07);                  // monitors
        light_pool(1760, 3160, 230, make_colour_rgb(255, 190, 90), 0.10);                  // vault gold
        light_pool(460, 2596, 70, make_colour_rgb(255, 80, 70), 0.06 + 0.04 * sin(_t * 4)); // checkpoint lamp

        draw_set_colour(make_colour_rgb(230, 220, 200));
        for (var i = 0; i < array_length(motes); i++) {
            var _m = motes[i];
            draw_set_alpha(0.15 + 0.15 * sin(_m.ph / 30));
            draw_rectangle(_m.x, _m.y, _m.x + 1, _m.y + 1, false);
        }
        draw_set_alpha(1);
    }
}

draw_set_colour(c_white);
draw_set_alpha(1);
