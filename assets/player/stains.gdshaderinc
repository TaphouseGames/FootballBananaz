// Dirt, grass and blood on a player's kit as a game goes on (see PlayerStains,
// which says where and how much). Included by the kit shaders, which call
// stain() last in fragment().
//
// A stain is a place on the body as it stands at rest (the mesh's CUSTOM0), so
// it stays on the cloth however the player moves, and it needs no texture of
// its own: every character has a different unwrapping. Places and sizes are in
// shares of the player's height (x across, y back, z up).
//
// The first few stains are the parts of the body that wear with every fall
// (knees, seat, elbows...); the rest are single marks, the newest over the
// oldest.

// How wet the players are and how much snow lies on them (MatchLook).
global uniform float soak;
global uniform float frost;

// How far the surface faces the sky (1 straight up), from each shader's vertex().
varying float frost_up;

const int STAIN_MAX = 32;
// How many of the stains are in use: 0 on a model nobody plays with.
uniform int stain_count = 0;
// The player's height in the mesh's own units.
uniform float stain_top = 1.0;
// How far out from the middle of him the shoulder and the elbow are, in the
// same units as the stains' places.
uniform vec2 stain_arm = vec2(0.12, 0.28);
// xyz the middle, w how far it reaches at full strength.
uniform vec4 stain_at[STAIN_MAX];
// xyz the way it is smeared (a unit vector), w how many times longer that way.
uniform vec4 stain_axis[STAIN_MAX];
// x soil, y grass, z blood (0..1 each), w a number of its own for its shape.
uniform vec4 stain_mix[STAIN_MAX];
// x the side of the body it is on (-1 front, 1 back, 0 all round; in between
// mostly that side), y 1 if it is on both the left and the right, z how dry
// its blood is (0 fresh, 1 dry), w how much of its blood is a soaked patch
// and not just spatter.
uniform vec4 stain_opt[STAIN_MAX];

float stain_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float stain_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(
		mix(stain_hash(cell), stain_hash(cell + vec3(1.0, 0.0, 0.0)), f.x),
		mix(stain_hash(cell + vec3(0.0, 1.0, 0.0)), stain_hash(cell + vec3(1.0, 1.0, 0.0)), f.x), f.y);
	float high = mix(
		mix(stain_hash(cell + vec3(0.0, 0.0, 1.0)), stain_hash(cell + vec3(1.0, 0.0, 1.0)), f.x),
		mix(stain_hash(cell + vec3(0.0, 1.0, 1.0)), stain_hash(cell + vec3(1.0, 1.0, 1.0)), f.x), f.y);
	return mix(low, high, f.z);
}

// Noise `freq` cells to a body height. Where a cell is smaller than a pixel
// (`px` is a pixel's size on the body) it evens out to grey, or a player far
// from the camera would sparkle.
float stain_grain(vec3 p, float freq, float px) {
	float keep = clamp(1.6 - px * freq * 1.3, 0.0, 1.0);
	return mix(0.5, stain_noise(p * freq), keep);
}

// `place` and `facing` are CUSTOM0's xyz and w; `cloth` is how much of the
// texel is kit (the rest is skin, hair or shoe, which take less dirt);
// `light` is the shading the model's own texture has there, about 1 on cloth
// in the open.
void stain(vec3 place, float facing, float cloth, float light, inout vec3 albedo, inout float rough) {
	vec3 p = place / stain_top;
	float px = length(fwidth(p));
	// The weather first, under the dirt. Wet through: cloth goes dark and
	// clings and shines, in streaks that run down it; skin and hair only shine.
	if (soak > 0.0) {
		float run = stain_grain(p * vec3(4.0, 4.0, 0.5), 44.0, px);
		float wet = soak * (0.75 + 0.25 * run);
		albedo *= mix(1.0, mix(0.9, 0.66, cloth), wet);
		rough = mix(rough, mix(0.28, 0.4, cloth), wet * 0.8);
	}
	// Snow settles, in patches, on whatever of him faces the sky as he stands
	// or crouches: the top of the head, the shoulders, a bent back. Not on
	// what is below the waist at rest (legs kick it off).
	if (frost > 0.0) {
		float patches = stain_grain(p + vec3(1.9, 4.4, 7.3), 26.0, px) * 0.6 + stain_grain(p, 70.0, px) * 0.4;
		// Not on the forearms and the hands, which never keep still.
		float trunk = 1.0 - smoothstep(mix(stain_arm.x, stain_arm.y, 0.35), stain_arm.y, abs(p.x));
		float on_top = smoothstep(0.55, 0.85, frost_up + (patches - 0.5) * 0.3) * smoothstep(0.45, 0.6, p.z) * trunk;
		float lies = on_top * smoothstep(0.55 - frost * 0.3, 0.7 - frost * 0.3, patches) * frost;
		albedo = mix(albedo, vec3(0.93, 0.95, 1.0), lies * 0.9);
		rough = mix(rough, 0.9, lies);
	}
	if (stain_count <= 0) {
		return;
	}
	float big = stain_grain(p + vec3(3.7, 1.3, 8.1), 11.0, px);
	float mid = stain_grain(p, 38.0, px);
	float fine = stain_grain(p + vec3(5.2, 9.4, 2.6), 115.0, px);
	// Cloth takes a stain along its weave: finer across the body than up it.
	float streaks = stain_grain(p * vec3(3.2, 3.2, 0.55), 60.0, px);
	vec3 both = vec3(abs(p.x), p.y, p.z);
	float cloud = big * 0.5 + mid * 0.32 + fine * 0.18;

	float soil = 0.0;
	float grass = 0.0;
	float blood = 0.0;
	float dry = 0.0;
	for (int i = 0; i < STAIN_MAX; i++) {
		if (i >= stain_count) {
			break;
		}
		vec4 amount = stain_mix[i];
		float strength = max(amount.x, max(amount.y, amount.z));
		if (strength <= 0.002) {
			continue;
		}
		vec4 at = stain_at[i];
		vec4 axis = stain_axis[i];
		vec4 opt = stain_opt[i];
		vec3 d = (opt.y > 0.5 ? both : p) - at.xyz;
		// A stain on the front or the back lies on that side however far the
		// belly or the seat sticks out: how deep in the body it is does not count.
		d.y *= 1.0 - abs(opt.x);
		float along = dot(d, axis.xyz);
		float aside = length(d - axis.xyz * along);
		// A faint stain is a small one: it spreads as it is ground in.
		float q = length(vec2(along / axis.w, aside)) / (at.w * mix(0.5, 1.0, strength));
		if (q > 1.8) {
			continue;
		}
		float side = mix(1.0, smoothstep(-0.45, 0.45, facing * sign(opt.x)), abs(opt.x));
		// Each has an edge of its own, torn by the noise.
		float torn = mix(big, mid, 0.3 + 0.15 * sin(amount.w * 37.0));
		float f = 1.0 - q + (torn - 0.5) * 0.9;
		// Rubbed in: a wash that thins out toward its edge, thicker in clouds
		// and along the weave.
		float wash = smoothstep(-0.1, 0.85, f) * side;
		grass += (1.0 - grass) * amount.y * wash * (0.45 + 0.55 * smoothstep(0.3, 0.72, cloud * 0.55 + streaks * 0.45));
		// Soil sits where he was pressed into the turf hardest, with grit round it.
		float caked = smoothstep(-0.05, 0.75, f) * (0.3 + 0.7 * smoothstep(0.34, 0.66, cloud)) * (0.75 + 0.25 * streaks) * (0.62 + 0.38 * mid);
		float grit = wash * smoothstep(0.7, 0.8, fine) * 0.5;
		soil += (1.0 - soil) * amount.x * max(caked * side, grit);
		// Blood: a soaked patch in the middle, drops flung round it.
		float patch = smoothstep(0.38, 0.62, f + (mid - 0.5) * 0.3) * opt.w;
		float spatter = smoothstep(0.69, 0.73, fine * 0.7 + mid * 0.3 + (1.0 - q) * 0.14) * smoothstep(1.45, 0.7, q);
		float b = amount.z * max(patch, spatter) * side;
		dry += b * opt.z;
		blood += b;
	}
	dry = dry / max(blood, 0.0001);
	blood = clamp(blood, 0.0, 1.0);

	float lit = clamp(light, 0.35, 1.2);
	// Skin and hair hold less of it than cloth does.
	float hold = mix(0.7, 1.0, cloth);
	// Grass dyes the cloth: the colour under it shows through, greener.
	albedo = mix(albedo, albedo * vec3(0.36, 0.6, 0.16) + vec3(0.004, 0.014, 0.001) * lit, grass * 0.9 * hold);
	// Soil lies on top of it, a colour of its own on any kit: dry earth, darker
	// where it is caked on thick.
	vec3 earth = mix(vec3(0.125, 0.088, 0.047), vec3(0.055, 0.036, 0.019), clamp(soil * 0.7 + fine * 0.4, 0.0, 1.0)) * lit;
	albedo = mix(albedo, earth, soil * 0.88 * hold);
	rough = mix(rough, 0.97, clamp(soil + grass * 0.4, 0.0, 1.0) * hold);
	// Fresh blood is bright and shines; dry it is dark, brown and dull.
	vec3 gore = mix(vec3(0.3, 0.004, 0.008), vec3(0.085, 0.006, 0.007), dry) * mix(1.0, lit, 0.5);
	albedo = mix(albedo, gore, blood * 0.94);
	rough = mix(rough, mix(0.2, 0.9, dry), blood);
}
