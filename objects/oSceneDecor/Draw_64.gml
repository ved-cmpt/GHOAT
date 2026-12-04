// =====================================================================
//  oSceneDecor -> Draw GUI
//  A soft vignette indoors (the front instance only).
// =====================================================================

if (role != "front") exit;
if (room == rm_barn) ui_vignette(display_get_gui_width(), display_get_gui_height(), 0.7);
if (room == Room1)   ui_vignette(display_get_gui_width(), display_get_gui_height(), 0.9);
