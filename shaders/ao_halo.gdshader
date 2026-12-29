shader_type canvas_item;
// Soft ambient occlusion cast out of the terrain onto whatever is behind it,
// using the scene's signed distance field (built from the terrain's light
// occluders). Drawn over the backdrop, under the scenery.

uniform float strength = 0.45;
uniform float reach = 90.0;
uniform vec3 tint : source_color = vec3(0.02, 0.05, 0.03);

void fragment() {
	// The distance field has the odd one-pixel seam where it reads too
	// close; of three nearby samples (not all on one line) keep the largest.
	vec2 px = SCREEN_PIXEL_SIZE * 2.0;
	float d = max(texture_sdf(screen_uv_to_sdf(SCREEN_UV)),
			max(texture_sdf(screen_uv_to_sdf(SCREEN_UV + px)), texture_sdf(screen_uv_to_sdf(SCREEN_UV + vec2(-px.x, px.y)))));
	float k = clamp(1.0 - d / reach, 0.0, 1.0);
	float a = d > 0.0 ? strength * k * k * k : 0.0;
	// Dither so the faint tail doesn't band.
	float n = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	a = max(0.0, a + (n - 0.5) * 0.01 * k);
	COLOR = vec4(tint, a);
}
