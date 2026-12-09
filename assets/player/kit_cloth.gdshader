shader_type spatial;
// Dresses (see tools/fit_uniform.py) a player whose kit is garments of
// their own, worn over a body made without one. Body and garments are one
// mesh; which of them a triangle is says the whole part of its UV's u:
//   0 the body (skin, hair, shoes: its own textures, nothing repainted)
//   1 the jersey, 2 the pants, 3 the socks
// (The fraction of u on a garment marks the sleeves and collar, 0.25 none to
// 0.75 all: not drawn now, kept for a kit with trim.)
// The home kit is a white jersey over pants in the team's colour, the away
// kit a jersey in the team's colour over white pants.
// No mask and no texture on the cloth: the team gives the colour, the weave is
// drawn here, the folds are the garment's own shape.
//
// Baked into the mesh, as for kit_person.gdshader:
//   UV.y     on a garment: how free the cloth is to move (1 at a hem, a cuff
//            or the end of a pant leg, 0 where it sits on the body)
//   CUSTOM0  xyz = place at rest (x across, y back, z up), w = the y of the
//            normal at rest (front is negative)
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap_anisotropic;
// Not read: PlayerModel sets it on every person.
uniform sampler2D mask_tex : hint_default_black;
// The name in the top quarter, the number below it (see PlayerModel).
uniform sampler2D kit_tex : filter_linear_mipmap_anisotropic, repeat_disable;

uniform bool plain = false;
uniform vec3 team_color : source_color = vec3(0.1, 0.3, 0.8);
uniform vec3 text_color : source_color = vec3(1.0);
uniform bool white_kit = false;
uniform vec3 white_color : source_color = vec3(0.94, 0.94, 0.92);
// Centre z, half width, half height.
uniform vec3 front_number = vec3(0.6, 0.06, 0.045);
uniform vec3 back_number = vec3(0.585, 0.07, 0.052);
uniform vec3 back_name = vec3(0.672, 0.095, 0.026);
// How strongly the weave shows, and how many holes of a jersey's mesh there
// are across a player's height.
uniform float weave = 1.0;
uniform float mesh_holes = 260.0;

// For tests/cloth_gallery.gd only: 1 shows the base layer (what is grey on
// the body between these two heights at rest) in a colour nothing else has,
// so a picture can be searched for it; 2 does and takes the cloth away, to
// see that the base layer is found at all.
uniform int leak_check = 0;
uniform vec2 leak_span = vec2(0.3, 0.78);

// The sway of what cloth is free to move (PlayerModel.sway), in the mesh's
// own space: how far it lags behind the body, and how far it flutters.
uniform vec3 cloth_lag = vec3(0.0);
uniform float cloth_flutter = 0.0;

// The light a body catches along its edge, which lifts it off the crowd
// behind it: stronger at night, under the lights (the `night` global, see
// MatchLook).
uniform float rim = 0.3;
// The flash laid over the whole player for a moment (Player.flash): its
// colour, and in a how much of it.
instance uniform vec4 flash = vec4(0.0);
global uniform float night;
// How much of the edge light there is in this match (MatchLook): more at night.
global uniform float rim_scale;

#include "stains.gdshaderinc"

varying vec4 rest;

void vertex() {
	rest = CUSTOM0;
	// How far this bit of him faces the sky, as he is now (stains.gdshaderinc).
	frost_up = (MODEL_NORMAL_MATRIX * NORMAL).y;
	if (UV.x > 0.999) {
		float wave = sin(TIME * 19.0 + dot(rest.xyz, vec3(23.0, 17.0, 31.0)) / max(stain_top, 0.001));
		VERTEX += (cloth_lag + NORMAL * (wave * cloth_flutter)) * UV.y;
	}
}

float print_alpha(vec3 box, vec2 cell_from, vec2 cell_size, float side) {
	vec2 uv = vec2(side * rest.x / box.y, (box.x - rest.z) / box.z) * 0.5 + 0.5;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		return 0.0;
	}
	vec4 print = texture(kit_tex, cell_from + uv * cell_size);
	return print.a * print.r;
}

// Where on the cloth a place is, flat: across and up on what faces front or
// back, back and up on the sides.
vec2 cloth_uv(float count) {
	float facing = smoothstep(0.35, 0.75, abs(rest.w));
	vec2 p = mix(vec2(rest.y, rest.z), vec2(rest.x, rest.z), facing);
	return p / stain_top * count;
}

// How much of a pattern as fine as `uv` is can still be told apart here: it
// fades out before it turns into sparkle on a player far from the camera.
float seen(vec2 uv) {
	return 1.0 - smoothstep(0.12, 0.4, max(fwidth(uv.x), fwidth(uv.y)));
}

// How dark the inside of the cloth is (seen up a sleeve or a pant leg). Not
// much darker than the outside: where two pant legs press into each other on
// thick thighs a sliver of inside shows, and should not read as a tear.
const float INSIDE = 0.8;

void fragment() {
	float part = floor(UV.x + 0.001);
	if (part < 0.5 || plain) {
		vec3 base = texture(albedo_tex, UV).rgb;
		float rough = texture(rough_tex, UV).g;
		stain(rest.xyz, rest.w, 0.0, 1.0, base, rough);
		ALBEDO = base;
		ROUGHNESS = rough;
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 0.8;
		RIM = min(rim * rim_scale, 1.0);
		RIM_TINT = 0.5;
		if (leak_check > 0 && rest.z > leak_span.x && rest.z < leak_span.y) {
			float most = max(base.r, max(base.g, base.b));
			float least = min(base.r, min(base.g, base.b));
			if (most > 0.25 && (most - least) / most < 0.14) {
				ALBEDO = vec3(0.0);
				EMISSION = vec3(4.0, 0.0, 4.0);
			}
		}
	} else {
		if (leak_check > 1) {
			discard;
		}
		vec3 color;
		float rough = 0.86;
		float dark = 0.0;
		if (part < 1.5) {
			// One kit is a white jersey over pants in the team's colour, the
			// other a jersey in the team's colour over white pants.
			color = white_kit ? white_color : team_color;
			float ink = 0.0;
			if (rest.w < -0.4) {
				ink = print_alpha(front_number, vec2(0.0, 0.25), vec2(1.0, 0.75), 1.0);
			} else if (rest.w > 0.4) {
				ink = max(print_alpha(back_number, vec2(0.0, 0.25), vec2(1.0, 0.75), -1.0),
					print_alpha(back_name, vec2(0.0), vec2(1.0, 0.25), -1.0));
			}
			color = mix(color, text_color, ink);
			// A football jersey is a mesh: rows of small holes, each row half
			// a hole along from the last. The print is solid.
			vec2 uv = cloth_uv(mesh_holes);
			uv.x += 0.5 * floor(uv.y);
			float hole = 1.0 - smoothstep(0.16, 0.3, length(fract(uv) - 0.5));
			dark = hole * 0.22 * seen(uv) * (1.0 - ink);
			rough = mix(rough, 0.6, ink);
		} else if (part < 2.5) {
			color = white_kit ? team_color : white_color;
			// Twill: fine lines up across the cloth.
			vec2 uv = cloth_uv(520.0);
			float line = abs(fract(uv.x + uv.y) - 0.5) * 2.0;
			dark = smoothstep(0.55, 1.0, line) * 0.14 * seen(uv);
			rough = 0.8;
		} else {
			color = team_color;
			// Ribs of a knitted sock, running up the leg.
			vec2 uv = cloth_uv(150.0);
			float rib = abs(fract(uv.x) - 0.5) * 2.0;
			dark = smoothstep(0.5, 1.0, rib) * 0.3 * seen(vec2(uv.x));
			rough = 0.95;
		}
		color *= 1.0 - dark * weave;
		stain(rest.xyz, rest.w, 1.0, 1.0, color, rough);
		ALBEDO = color;
		ROUGHNESS = rough;
		// The soft light cloth catches at its edges.
		RIM = min(rim * rim_scale, 1.0);
		RIM_TINT = 0.8;
		if (!FRONT_FACING) {
			// The inside of a sleeve or a leg: in shadow.
			ALBEDO = color * INSIDE;
			NORMAL = -NORMAL;
		}
	}
	// Over everything, cloth and skin alike, and not lit.
	ALBEDO *= 1.0 - flash.a;
	EMISSION += flash.rgb * flash.a;
}
