shader_type canvas_item;
// Ground material. Everything is worked out per pixel from world position
// and the scene's signed distance field (how deep inside the terrain this
// pixel is, and which way the nearest surface faces):
//   - topsoil grading into dark clay, with wavy strata and fine grain
//   - stones and boulders embedded in it, more of them deeper down, each
//     a lit dome with an occlusion ring where it meets the soil
//   - a mossy skin and dark humus band under every upward-facing surface,
//     moss creeping over walls, root threads near the surface
//   - undersides of overhangs and the deep interior falling into shadow
// It also writes a normal so glowing things light the stones and moss.

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 soil_top : source_color = vec3(0.45, 0.31, 0.2);
uniform vec3 soil_deep : source_color = vec3(0.16, 0.11, 0.085);
uniform vec3 rock_light : source_color = vec3(0.62, 0.6, 0.55);
uniform vec3 rock_dark : source_color = vec3(0.3, 0.29, 0.28);
uniform vec3 moss_dark : source_color = vec3(0.17, 0.36, 0.13);
uniform vec3 moss_light : source_color = vec3(0.5, 0.74, 0.27);
uniform float rockiness = 0.1;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec2 hash22(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float hash12(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 15731.743);
}

// Nearest cell centre: xy = this pixel relative to the centre, z = distance,
// w = the cell's random value.
vec4 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec4 best = vec4(0.0, 0.0, 9.0, 0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 d = f - (g + 0.15 + hash22(i + g) * 0.7);
			float dist = length(d * vec2(1.0, 1.25));
			if (dist < best.z) {
				best = vec4(d, dist, hash12(i + g));
			}
		}
	}
	return best;
}

void fragment() {
	vec2 sdf_uv = screen_uv_to_sdf(SCREEN_UV);
	// The distance field has the odd one-pixel seam where it reads too
	// shallow; of three nearby samples (not all on one line) keep the deepest.
	vec2 px = SCREEN_PIXEL_SIZE * 2.0;
	float depth = max(0.0, -min(texture_sdf(sdf_uv),
			min(texture_sdf(screen_uv_to_sdf(SCREEN_UV + px)), texture_sdf(screen_uv_to_sdf(SCREEN_UV + vec2(-px.x, px.y))))));
	vec2 out_n = texture_sdf_normal(sdf_uv);

	float big = texture(noise, world * 0.0011).r;
	float mid = texture(noise, world * 0.0047).r;
	float fine = texture(noise, world * 0.021).r;
	float grain = texture(noise, world * 0.093).r;
	float d = depth + (mid - 0.5) * 50.0;

	// Soil.
	vec3 col = mix(soil_top, soil_deep, smoothstep(10.0, 460.0, d + (big - 0.5) * 180.0));
	float strata = sin(world.y * 0.045 + big * 9.0 + mid * 4.0);
	col *= 0.9 + 0.1 * strata + 0.22 * (fine - 0.5) + 0.16 * (grain - 0.5);
	vec3 n = normalize(vec3((fine - 0.5) * 0.8, (grain - 0.5) * 0.8, 1.0));

	// Embedded stones: boulders and pebbles.
	// Stones cluster in bands and pockets rather than spreading evenly.
	float pocket = smoothstep(0.42, 0.68, texture(noise, world * 0.0023 + 3.7).r);
	float rock_amt = clamp(rockiness + smoothstep(60.0, 560.0, d) * 0.3 + pocket * 0.45, 0.0, 0.85);
	for (int layer = 0; layer < 3; layer++) {
		float scale = layer == 0 ? 74.0 : (layer == 1 ? 30.0 : 11.0);
		vec4 c = cells(world / scale + float(layer) * 17.3);
		float r = 0.16 + 0.26 * fract(c.w * 7.31);
		float keep = step(c.w, rock_amt * (layer == 0 ? 0.5 : (layer == 1 ? 0.55 : 0.7)));
		col *= 1.0 - smoothstep(r + 0.2, r, c.z) * keep * 0.4;
		if (keep > 0.5 && c.z < r) {
			vec2 o = c.xy / r;
			float h = sqrt(max(0.0, 1.0 - dot(o, o)));
			vec3 sn = normalize(vec3(o, h + 0.35));
			float lit = clamp(dot(sn, normalize(vec3(0.45, -0.75, 0.55))), 0.0, 1.0);
			vec3 rc = mix(rock_dark, rock_light, 0.3 + 0.55 * fract(c.w * 13.1));
			// Warm sandstone, cool slate and soil-stained stones.
			rc *= mix(vec3(1.0), vec3(1.12, 0.98, 0.82), fract(c.w * 3.7));
			rc = mix(rc, col * 1.6, 0.25 * fract(c.w * 5.3));
			rc *= 0.5 + 0.65 * lit;
			rc *= 0.88 + 0.24 * grain;
			// Cracks.
			rc *= 1.0 - smoothstep(0.03, 0.0, abs(texture(noise, world * 0.05 + c.w * 9.0).r - 0.5)) * 0.4;
			col = rc;
			n = sn;
		}
	}

	float up = smoothstep(-0.3, -0.75, out_n.y);
	float down = smoothstep(0.3, 0.75, out_n.y);
	float side = 1.0 - max(up, down);

	// Root threads near the surface.
	float rn = texture(noise, world * vec2(0.011, 0.026)).r;
	float roots = smoothstep(0.03, 0.0, abs(rn - 0.5)) * smoothstep(110.0, 25.0, depth);
	col = mix(col, vec3(0.32, 0.21, 0.13) * (0.8 + 0.4 * grain), roots * 0.6);

	// Humus band and moss skin under upward faces.
	float cap = (11.0 + 9.0 * fine + 7.0 * mid) * up;
	float humus = smoothstep(cap + 38.0, cap, depth) * up;
	col = mix(col, col * vec3(0.5, 0.45, 0.4), humus * 0.65);
	if (depth < cap) {
		float m = fine * 0.55 + grain * 0.45;
		vec3 mc = mix(moss_dark, moss_light, smoothstep(0.3, 0.8, m));
		mc *= 0.7 + 0.45 * smoothstep(cap, 0.0, depth);
		col = mix(col, mc, smoothstep(cap, max(cap - 4.0, 0.0), depth));
		n = normalize(vec3((fine - 0.5) * 1.6, (grain - 0.5) * 1.6, 1.0));
	}

	// Moss creeping over walls in patches.
	float wm = side * smoothstep(0.5, 0.6, mid + fine * 0.25) * smoothstep(16.0 + 14.0 * fine, 3.0, depth);
	col = mix(col, mix(moss_dark, moss_light, grain * 0.8), wm);

	// Shadow under overhangs, and ambient occlusion deep inside.
	col *= 1.0 - down * smoothstep(70.0, 0.0, depth) * 0.5;
	col *= mix(1.0, 0.45, smoothstep(0.0, 420.0, depth));
	// Sky light catching the top edge.
	col += vec3(0.08, 0.1, 0.04) * up * smoothstep(4.0, 0.0, depth);

	COLOR = vec4(col, 1.0);
	NORMAL = n;
}
