shader_type spatial;
// The advertising boards on the wall round the field: screens, not paint.
// Each shows two advertisements in turn, the next one rolling down over the
// last, out of the one picture Stadium bakes them all into (AdArt draws
// them), and each advertisement moves in its own way (AdArt.Motion). After a
// touchdown every board shows the same thing for a few seconds (`takeover`).
// Lit from inside: bright by day, shining at night.
//
// Baked into the mesh (Stadium._build_boards):
//   UV       across the board (0 at its left as seen from the field) and down
//   UV2      the motion of its first and of its second advertisement
//   COLOR    r, g = the cells of its two advertisements / 255; b = where in
//            the turn it starts (0..1); a = its width in yards / 16
render_mode specular_schlick_ggx;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Cells across and down the picture. Nothing is drawn from it until `baked`.
uniform vec2 grid = vec2(2.0, 9.0);
uniform bool baked = false;
// Seconds an advertisement stays, and the share of that it takes to roll in.
uniform float stay = 9.0;
uniform float roll_share = 0.05;
// How high a board is, in yards, and how many lamps a yard its screen has.
uniform float board_height = 1.8;
uniform float lamps = 30.0;
// Its own light by day, and how much more of it there is at night.
uniform float day_light = 0.5;
uniform float night_light = 1.5;
// After a touchdown: how far the boards are given over to it (0..1), the
// scorers' colour, and the cell with the word in it.
uniform float takeover = 0.0;
uniform vec3 takeover_color : source_color = vec3(0.9, 0.7, 0.1);
uniform float takeover_cell = 0.0;
global uniform float night;

// The picture of cell `cell` at `at` (0..1 across and down it).
vec3 cell_color(float cell, vec2 at, vec2 dx, vec2 dy) {
	vec2 corner = vec2(mod(cell, grid.x), floor(cell / grid.x));
	// Kept off the very edge, where the next cell's colour would bleed in.
	vec2 uv = (corner + clamp(at, vec2(0.004, 0.012), vec2(0.996, 0.988))) / grid;
	return textureGrad(atlas, uv, dx / grid, dy / grid).rgb;
}

// One advertisement with what its `motion` does to it.
vec3 advert(float cell, float motion, vec2 at, float phase, vec2 dx, vec2 dy) {
	vec2 uv = at;
	if (motion > 0.5 && motion < 1.5) {
		uv.x = fract(uv.x + TIME * 0.07);
	}
	vec3 color = cell_color(cell, uv, dx, dy);
	if (motion < 0.5) {
		// A shine that crosses it now and then.
		float sweep = fract(TIME * 0.22 + phase) * 3.0 - 0.5;
		color += vec3(0.4) * (1.0 - smoothstep(0.0, 0.09, abs(at.x - at.y * 0.25 - sweep)));
	} else if (motion > 1.5 && motion < 2.5) {
		color *= 0.85 + 0.25 * sin(TIME * 4.0 + phase * 6.283);
	} else if (motion > 2.5) {
		// Arrows running along its top and bottom edges.
		float edge = smoothstep(0.82, 0.86, abs(at.y - 0.5) * 2.0);
		float arrows = step(0.55, fract(at.x * 14.0 + abs(at.y - 0.5) * 3.0 - TIME * 1.4));
		color = mix(color, color * 0.5 + vec3(0.5), edge * arrows * 0.8);
	}
	return color;
}

void fragment() {
	vec3 color = vec3(0.05, 0.06, 0.09);
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	float width = COLOR.a * 16.0;
	if (baked) {
		float first = floor(COLOR.r * 255.0 + 0.5);
		float second = floor(COLOR.g * 255.0 + 0.5);
		// A turn is the first advertisement, then the second.
		float turn = fract(TIME / (stay * 2.0) + COLOR.b) * 2.0;
		bool on_second = turn >= 1.0;
		float rolled = smoothstep(0.0, roll_share, fract(turn));
		// The one coming in rolls down from the top over the one going out.
		bool incoming = UV.y < rolled;
		vec2 at = vec2(UV.x, incoming ? UV.y + 1.0 - rolled : UV.y - rolled);
		bool show_second = incoming == on_second;
		color = advert(show_second ? second : first, show_second ? UV2.y : UV2.x, at, COLOR.b, dx, dy);
		if (takeover > 0.0) {
			// The word runs along the wall, white on the scorers' colour, and
			// the whole of it beats.
			vec2 run = vec2(fract(UV.x + TIME * 0.35), UV.y);
			float word = cell_color(takeover_cell, run, dx, dy).r;
			float beat = 0.75 + 0.25 * sin(TIME * 14.0);
			vec3 party = mix(takeover_color * 0.8, vec3(1.0), word) * beat;
			color = mix(color, party, takeover);
		}
	}
	// Close to, a screen is rows of lamps.
	vec2 lamp = vec2(UV.x * width, UV.y * board_height) * lamps;
	float dot_ = 1.0 - smoothstep(0.3, 0.5, length(fract(lamp) - 0.5));
	float near = 1.0 - smoothstep(0.15, 0.5, max(fwidth(lamp.x), fwidth(lamp.y)));
	color *= mix(1.0, 0.5 + 0.75 * dot_, near);

	ALBEDO = color * 0.35;
	EMISSION = color * (day_light + night_light * night);
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
}
