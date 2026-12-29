shader_type canvas_item;
render_mode unshaded, blend_mix;
// Swaying scenery that makes its own light (glowcaps, crystals), so the
// ambient darkness doesn't dim it.
#include "res://shaders/wind.gdshaderinc"

uniform float strength = 1.0;

void vertex() {
	if (UV.x > 0.0) {
		vec2 w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
		VERTEX += wind_offset(w, UV.x, strength, TIME);
	}
}
