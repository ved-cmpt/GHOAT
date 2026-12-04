// =====================================================================
//  oNavArrow -> Draw
//  A bobbing route marker in the Night Ledger style: a red pixel chevron
//  with an ink outline, and its label on a dark plate. It never blocks
//  anything.
// =====================================================================

if (until_skylight && !instance_exists(oSkylight)) exit;

// In a heist, the route reverses once the vault has been robbed.
var _dir   = arrow_dir;
var _label = arrow_label;
if (instance_exists(oHeist)) {
    var _heist = instance_find(oHeist, 0);
    if (_heist.vault_looted) {
        _dir   = after_dir;
        _label = after_label;
    }
}
if (_dir == "") exit;

var _bob = round(sin(current_time / 180) * 6);
var _ax  = x;
var _ay  = y;
if (_dir == "left")       _ax -= _bob;
else if (_dir == "right") _ax += _bob;
else                      _ay += _bob;

// Chevron, drawn twice: ink outline, then red.
var _ang = 0;
if (_dir == "left") _ang = 180;
if (_dir == "down") _ang = 270;
for (var k = 0; k < 2; k++) {
    var _s = (k == 0) ? 22 : 18;
    draw_set_colour((k == 0) ? UI_INK : UI_RED);
    var _tx = _ax + lengthdir_x(_s, _ang);
    var _ty = _ay + lengthdir_y(_s, _ang);
    var _bx1 = _ax + lengthdir_x(_s, _ang + 140);
    var _by1 = _ay + lengthdir_y(_s, _ang + 140);
    var _bx2 = _ax + lengthdir_x(_s, _ang - 140);
    var _by2 = _ay + lengthdir_y(_s, _ang - 140);
    draw_triangle(_tx, _ty, _bx1, _by1, _bx2, _by2, false);
}
// A bone notch makes it read as a chevron rather than a blob.
draw_set_colour(UI_BONE);
draw_triangle(_ax + lengthdir_x(6, _ang), _ay + lengthdir_y(6, _ang),
              _ax + lengthdir_x(10, _ang + 150), _ay + lengthdir_y(10, _ang + 150),
              _ax + lengthdir_x(10, _ang - 150), _ay + lengthdir_y(10, _ang - 150), false);

if (_label != "") {
    var _lw = ui_width(_label, global.font_ui, 2) + 16;
    ui_plate(x - _lw * 0.5, y - 58, x + _lw * 0.5, y - 36, 0.75);
    ui_text(x, y - 47, _label, global.font_ui, 2, UI_BONE, fa_center, fa_middle, 1);
}

draw_set_colour(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
