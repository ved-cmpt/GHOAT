// =====================================================================
//  oStoryIntro -> Step
// =====================================================================

t++;
fade = max(0, fade - 0.05);

var _count = array_length(panels);
var _advance = input_pressed("confirm") || input_pressed("interact") || mouse_check_button_pressed(mb_left);

// Skip the whole intro.
if (input_pressed("back") || input_pressed("pause")) {
    input_consume();
    finish();
    exit;
}

if (index < _count) {
    var _len = string_length(panels[index].text);
    chars = min(_len, chars + type_speed);

    if (_advance) {
        input_consume();
        if (chars < _len) {
            chars = _len;          // first press finishes the line
        } else {
            next_panel();
        }
    } else if (chars >= _len && t > _len / type_speed + hold_time) {
        next_panel();
    }
} else {
    // Closing title card.
    if (_advance || t > end_time) {
        input_consume();
        finish();
    }
}
