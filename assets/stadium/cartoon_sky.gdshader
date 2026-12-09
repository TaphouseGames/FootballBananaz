shader_type sky;

// A bright cartoon sky: a blue that pales towards the horizon, a round sun
// where the scene's light comes from, and a few puffy clouds that drift by.
// The clouds are left out of the picture the lighting is taken from, so the
// light on the field does not change as they move.

global uniform float lightning;
uniform vec3 top_color : source_color = vec3(0.07, 0.42, 0.96);
uniform vec3 horizon_color : source_color = vec3(0.56, 0.86, 1.0);
uniform vec3 ground_color : source_color = vec3(0.3, 0.52, 0.34);
uniform vec3 cloud_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shade_color : source_color = vec3(0.74, 0.86, 1.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.93, 0.55);
/// Share of the places for a cloud that hold one (0 to 1).
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.65;
/// How much of the sky is one sheet of cloud (0 a clear day, 1 the worst weather).
uniform float overcast : hint_range(0.0, 1.0) = 0.0;
/// Places for a cloud once round the horizon: more makes smaller clouds.
uniform float cloud_columns = 20.0;
/// How fast the clouds drift round, in places a second.
uniform float cloud_speed = 0.02;
/// Width of the sun, as a share of the sky.
uniform float sun_size : hint_range(0.0, 0.3) = 0.06;
/// How strongly the stars show (0 by day, 1 at night: see MatchLook).
uniform float stars : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float smooth_min(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float smooth_max(float a, float b, float k) {
	return -smooth_min(-a, -b, k);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Soft mottling for a sky that is all cloud: four sizes of noise, each turned
// against the last.
float billows(vec2 p) {
	const mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float sum = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += weight * vnoise(p);
		p = turn * p * 2.03 + 7.1;
		weight *= 0.5;
	}
	return sum / 0.9375;
}

// Distance to the edge of the cloud of one cell (negative inside): a heap of
// seven round puffs, each cloud's of its own sizes and places, big and high in
// the middle and small at the ends, on an underside that is soft and nearly
// flat. Only the two rows of cells nearest the horizon hold clouds.
float cloud_distance(vec2 p, vec2 cell) {
	if (cell.y < 0.0 || cell.y > 1.0) {
		return 1.0;
	}
	vec2 id = vec2(mod(cell.x, cloud_columns), cell.y);
	float seed = hash(id);
	if (seed > cloud_cover) {
		return 1.0;
	}
	float pick = seed / max(cloud_cover, 0.001);
	// The lower row sits just over the top of the stands, which is all of the
	// sky the cameras on the field get to see.
	float height = cell.y < 0.5 ? 0.2 + 0.4 * hash(id + 3.7) : 0.3 + 0.4 * hash(id + 3.7);
	vec2 centre = cell + vec2(0.3 + 0.4 * hash(id + 7.1), height);
	float size = 0.85 + 0.75 * pick;
	vec2 q = (p - centre) / size;
	// Wider than it is high, some clouds more than others.
	float wide = 0.5 + 0.22 * hash(id + 5.3);
	float d = 1.0;
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float t = (fi + 0.5) / 7.0 - 0.5;
		vec2 jitter = vec2(hash(id + fi * 1.9 + 11.0), hash(id + fi * 2.7 + 23.0));
		float arch = 1.0 - 4.0 * t * t;
		float radius = mix(0.04, 0.1, arch) * (0.75 + 0.5 * jitter.x);
		vec2 at = vec2(t * wide + (jitter.y - 0.5) * 0.05, radius * 0.6 + arch * 0.05 * jitter.y);
		d = smooth_min(d, length(q - at) - radius, 0.04);
	}
	// The underside: rounded at the corners, and a little wavy.
	float under = -q.y - 0.012 + 0.006 * sin(q.x * 41.0 + seed * 20.0);
	d = smooth_max(d, under, 0.03);
	return d * size;
}

float clouds_at(vec2 p) {
	vec2 cell = floor(p);
	float d = 1.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			d = min(d, cloud_distance(p, cell + vec2(float(x), float(y))));
		}
	}
	return d;
}

void sky() {
	float up = EYEDIR.y;
	vec3 color = mix(horizon_color, top_color, pow(clamp(up, 0.0, 1.0), 0.55));
	color = mix(color, ground_color, smoothstep(0.0, -0.06, up));

	if (!AT_CUBEMAP_PASS && up > 0.0) {
		if (stars > 0.0) {
			// A star in one cell in a few hundred of a grid laid over the sky,
			// each with a brightness of its own, fainter toward the horizon.
			vec3 at = EYEDIR * 90.0;
			vec3 cell = floor(at);
			float seed = hash(cell.xy + cell.z * 17.3);
			float spot = 1.0 - smoothstep(0.0, 0.35, length(fract(at) - 0.5));
			color += vec3(0.85, 0.9, 1.0) * step(0.994, seed) * spot * stars * smoothstep(0.05, 0.4, up) * (0.4 + 0.6 * hash(cell.yz + 3.1));
		}
		if (LIGHT0_ENABLED) {
			float to_sun = distance(EYEDIR, LIGHT0_DIRECTION);
			color = mix(color, sun_color, 0.35 * smoothstep(sun_size * 3.0, sun_size, to_sun));
			color = mix(color, sun_color, smoothstep(sun_size, sun_size * 0.92, to_sun));
		}

		// The clouds stand round the horizon as if painted on a wall, so they
		// keep their shape low in the sky, which is where they are seen from
		// inside the stadium.
		vec2 p = vec2(atan(EYEDIR.x, EYEDIR.z) / TAU + 0.5, asin(clamp(up, 0.0, 1.0)) / TAU) * cloud_columns;
		p.x += cloud_speed * TIME;
		float d = clouds_at(p);
		// Lit from above: the underside in shade, going over softly, and the
		// crowns a touch brighter than the body.
		float lit = clouds_at(p - vec2(0.02, 0.045));
		vec3 cloud = mix(cloud_shade_color, cloud_color, smoothstep(0.03, -0.03, lit));
		cloud = mix(cloud, cloud_shade_color, 0.25 * smoothstep(-0.02, -0.14, d));
		// Under an overcast the single clouds sink into the grey.
		color = mix(color, cloud, smoothstep(0.006, -0.006, d) * (1.0 - 0.75 * overcast));
	}
	if (!AT_CUBEMAP_PASS && up > -0.02 && overcast > 0.0) {
		// A sky all of cloud: a low ceiling of soft billows that drifts,
		// darker in its folds, closing in toward the horizon.
		vec2 over = EYEDIR.xz / (max(up, 0.0) + 0.22);
		over += vec2(cloud_speed * TIME * 1.5, 0.0);
		float fold = billows(over * 1.3);
		float fine = billows(over * 3.1 + 13.0);
		float body = smoothstep(0.25, 0.8, fold * 0.75 + fine * 0.25);
		vec3 deck = mix(cloud_shade_color * 0.72, mix(cloud_shade_color, cloud_color, 0.6), body);
		deck = mix(deck, horizon_color, 0.35 * smoothstep(0.25, 0.0, up));
		color = mix(color, deck, overcast * 0.85);
	}
	// Lightning: the whole sky goes white for an instant.
	COLOR = mix(color, vec3(0.92, 0.95, 1.0), lightning * 0.5);
}
