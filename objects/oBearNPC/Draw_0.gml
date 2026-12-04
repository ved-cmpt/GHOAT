// =====================================================================
//  oBearNPC -> Draw
// =====================================================================

// Soft drop shadow under the sprite.
draw_sprite_ext(sprite_index, 0, x + 6, y + 8,
                image_xscale, image_yscale, image_angle, c_black, 0.22 * image_alpha);
draw_self();

// Name plate and talk prompt (scrInteract).
if (!leaving) {
    npc_draw_tag("MR. BEARINGTON", "", c_white, "TALK");
}
