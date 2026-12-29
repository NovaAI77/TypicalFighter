shader_type canvas_item;
uniform sampler2D now_ : filter_linear, repeat_disable; // what has just been on the screen, piling up slowly
void fragment() { COLOR = vec4(texture(now_, UV).rgb, .16); }
