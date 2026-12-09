shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A wet blood splat on the turf, drawn as a flat quad by FieldFx. The quad is
// stretched along the direction the drop was travelling, and the shape with it.
// INSTANCE_CUSTOM.x = random seed, y = 1 for a pool and 0 for a drop that
// landed. COLOR is the tint and opacity.
//
// The shape is one distance to its edge (a body with lobes and a few fingers,
// round drops flung round it), so the edge can be as soft as a pixel is wide:
// sharp close up, and no jagged steps from the game's camera.

// How much snow lies on the field (MatchLook).
global uniform float snow_cover;
varying vec4 custom;
// Where on the field, in yards: the grass shows through the same from any splat.
varying vec2 ground;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Three sizes of noise, each turned against the last so no grid shows.
float clouds(vec2 p) {
	const mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float sum = 0.5 * vnoise(p);
	p = turn * p * 2.03 + 11.7;
	sum += 0.3 * vnoise(p);
	p = turn * p * 2.01 + 5.3;
	return sum + 0.2 * vnoise(p);
}

// Round drops, at most one to a cell of a `cells` x `cells` grid over the quad:
// how far inside the nearest one `c` is (negative outside). They get smaller
// and fewer toward the quad's edge; `many` (0..1) is how many of the cells
// have one.
float drops(vec2 c, float cells, vec2 seed, float many) {
	vec2 cell = floor(c * cells);
	vec2 at = (cell + 0.3 + 0.4 * hash2(cell + seed)) / cells;
	float size = hash(cell + seed + 17.3);
	float radius = (0.07 + 0.2 * size * size) / cells;
	radius *= step(mix(0.85, 0.3, many), hash(cell + seed + 4.1)) * (1.0 - smoothstep(0.5, 0.92, length(at)));
	return radius - length(c - at);
}

void vertex() {
	custom = INSTANCE_CUSTOM;
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 c = (UV - 0.5) * 2.0;
	vec2 seed = vec2(custom.x * 73.0, custom.x * 31.0 + 9.0);
	// No two alike: each has its own share of body, fingers, tail and drops,
	// from a round blot to a splash to a streak to a loose handful of drops.
	vec2 kind = hash2(seed + 3.3);
	vec2 more = hash2(seed + 41.9);
	// The pool under a man who went down is always a full one.
	float pool = custom.y;
	float size = mix(mix(0.1, 0.36, kind.x), 0.4, pool);
	float spiky = kind.y * kind.y;
	float tail = smoothstep(0.45, 1.0, more.x) * (1.0 - pool);
	float loose = more.y;
	// A streak has its body at the back and runs out ahead of it.
	c.x += 0.3 * tail;
	float r = length(c);
	vec2 way = c / max(r, 0.0001);
	// The body: broad lobes, fingers where it ran, a wavering edge.
	float lobes = vnoise(way * 1.7 + seed);
	float fingers = pow(vnoise(way * mix(2.6, 5.5, more.y) + seed * 1.7), 3.0);
	float ahead = pow(max(way.x, 0.0), 8.0) * (0.6 + 0.4 * vnoise(vec2(c.y * 9.0, seed.x)));
	float edge = size + 0.2 * lobes * (0.4 + size * 2.0) + 0.34 * fingers * spiky + 0.5 * ahead * tail
			+ 0.14 * (clouds(c * 3.5 + seed) - 0.5);
	float body = edge - r;
	float inside = max(body, max(drops(c, 4.0, seed, loose), drops(c + 0.37, 8.0, seed + 23.0, loose)));
	// In a puddle (custom.z) it is a cloud in the water: no hard edge.
	float water = custom.z;
	float soft = max(max(fwidth(inside), 0.012), 0.22 * water);
	float shape = smoothstep(-soft, soft, inside);
	// Deep in the middle, thin toward the edge.
	float thick = smoothstep(0.0, 0.3, body);
	// The grass stands up through the thin of it.
	float px = length(fwidth(ground));
	float blades = mix(0.5, vnoise(ground * 48.0), clamp(1.6 - px * 62.0, 0.0, 1.0));
	float soaked = mix(mix(0.4, 1.0, smoothstep(0.3, 0.65, blades)), 1.0, thick);
	// On snow there are no blades to stand through it: it soaks in whole.
	// (White showing through in a fine pattern shimmers as the camera moves:
	// the blood and the snow seem to fight over who is on top.)
	float on_snow = smoothstep(0.15, 0.5, snow_cover);
	soaked = mix(soaked, 1.0, on_snow);
	// Darker where it is deep, a darker line where its edge has set, and
	// uneven all over.
	float rim = 1.0 - 0.2 * smoothstep(0.07, 0.0, inside);
	ALBEDO = COLOR.rgb * mix(1.0, 0.5, thick) * rim * (0.82 + 0.36 * clouds(c * 5.0 + seed.yx));
	// Brighter on the white, and thinning to pink at its edge.
	ALBEDO = mix(ALBEDO, ALBEDO * 1.35 + vec3(0.16, 0.03, 0.04) * (1.0 - thick), on_snow);
	// Low specular: at the game camera's shallow angle a mirror-like splat would
	// reflect the sky and turn pink.
	ROUGHNESS = mix(0.6, 0.28, thick);
	SPECULAR = 0.12;
	// Thinned by the water, in swirls, paler, and over the grass, not in it.
	float swirl = clouds(c * 2.6 + seed.yx * 0.7);
	ALBEDO = mix(ALBEDO, COLOR.rgb * 1.5 + vec3(0.1, 0.02, 0.02), water * 0.6);
	ROUGHNESS = mix(ROUGHNESS, 0.2, water);
	ALPHA = shape * mix(soaked, 1.0, water) * COLOR.a * mix(1.0, (0.25 + 0.5 * swirl) * (0.45 + 0.55 * thick), water);
}
