// =====================================================================
//  oGoatScout -> Draw
// =====================================================================

// Soft shadow for the photo-sticker cutout.
draw_sprite_ext(sprite_index, 0, x + 6, y + 8,
                image_xscale, image_yscale, image_angle, c_black, 0.22);
draw_self();

// Red cap. The sprite origin is centred so it spans bbox_top - 6 .. +6.
draw_sprite(sScoutCap, 0, x, bbox_top);

// Name plate and talk prompt (scrInteract). The role says whether the
// job board is open yet, and the prompt word says what E will do.
var _unlocked = flag_get("scarecrow_defeated");
var _role     = _unlocked ? "JOB BOARD" : "BOARD LOCKED";
var _role_col = _unlocked ? make_colour_rgb(150, 205, 140) : make_colour_rgb(222, 120, 96);
var _verb     = _unlocked ? "JOBS"
              : (flag_get("scarecrow_pending") ? "LESSON" : "TALK");
// Once the board is open, his plate pulses red so the way to the next
// job is easy to spot from across the barn.
npc_draw_tag("SCOUT", _role, _role_col, _verb, _unlocked);
