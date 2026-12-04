// =====================================================================
//  oGoatElder -> Draw
// =====================================================================

// Soft shadow for the photo-sticker cutout.
draw_sprite_ext(sprite_index, 0, x + 6, y + 8,
                image_xscale, image_yscale, image_angle, c_black, 0.22);
draw_self();

// White beard.
draw_sprite(sElderBeard, 0, x, y - 2);

// Name plate and talk prompt (scrInteract).
npc_draw_tag("ELDER", "UPGRADES", make_colour_rgb(214, 190, 140),
             flag_get("elder_met") ? "SHOP" : "TALK");
