shader_type canvas_item;
#include "res://shaders/wind.gdshaderinc"

uniform float strength = 1.0;

void vertex() {
	if (UV.x > 0.0) {
		vec2 w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
		VERTEX += wind_offset(w, UV.x, strength, TIME);
	}
}
