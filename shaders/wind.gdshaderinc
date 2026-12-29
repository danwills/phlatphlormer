// Shared wind for Paint meshes. UV.x is how much a vertex is free to move:
// 0 at roots and trunks, up to 1 at leaf and blade tips. Gusts roll across
// the world from left to right.

vec2 wind_offset(vec2 world, float s, float strength, float time) {
	float gust = smoothstep(-0.3, 1.0, sin(time * 0.55 - world.x * 0.0021));
	float flutter = sin(time * 2.3 + world.x * 0.023 + world.y * 0.017) + 0.45 * sin(time * 4.1 + world.x * 0.061 - world.y * 0.03);
	return s * strength * vec2(flutter * 1.6 + gust * 5.0, 0.6 * sin(time * 3.1 + world.x * 0.037) - gust * 0.8);
}
