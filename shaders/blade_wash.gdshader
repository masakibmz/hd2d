shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;

// Only this material requests a colour copy. A scuffed, sub-two-pixel
// displacement on the air side of the edge, never a fullscreen distortion.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
#define EDGE_REFRACTION
#include "blade_flow.gdshaderinc"
