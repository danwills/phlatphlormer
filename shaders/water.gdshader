shader_type canvas_item;
// Pond water: refracts what's behind it, deepens with depth, ripples with
// caustics and catches a bright line at the surface.

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float surface_y = 0.0;
uniform vec3 shallow : source_color = vec3(0.3, 0.62, 0.62);
uniform vec3 deep : source_color = vec3(0.03, 0.12, 0.17);

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float depth = world.y - surface_y;
	vec2 wob = (texture(noise, world * 0.008 + vec2(TIME * 0.03, TIME * 0.01)).rg - 0.5) * 0.02;
	vec3 behind = texture(screen, SCREEN_UV + wob * smoothstep(0.0, 30.0, depth)).rgb;
	float k = smoothstep(0.0, 280.0, depth);
	vec3 col = mix(behind * shallow * 1.5, deep, 0.35 + 0.6 * k);
	float c1 = texture(noise, world * 0.018 + vec2(TIME * 0.05, TIME * 0.02)).r;
	float c2 = texture(noise, world * 0.021 - vec2(TIME * 0.04, -TIME * 0.03)).r;
	col += pow(1.0 - abs(c1 - c2), 10.0) * (1.0 - k) * vec3(0.35, 0.55, 0.5);
	col += smoothstep(6.0, 0.0, depth) * vec3(0.5, 0.6, 0.6);
	COLOR = vec4(col, 0.92);
}
