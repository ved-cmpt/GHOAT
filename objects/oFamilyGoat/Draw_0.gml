// =====================================================================
//  oFamilyGoat -> Draw
// =====================================================================

draw_sprite_ext(sprite_index, 0, x + 6, y + 8,
                image_xscale, image_yscale, image_angle, c_black, 0.22);
draw_self();

// Name plate and talk prompt (scrInteract).
npc_draw_tag("MAMA GOAT", "", c_white, "TALK");
