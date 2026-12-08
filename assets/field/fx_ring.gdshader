shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// A ring on the turf that FieldFx grows and fades: the shock of a hit, or with
// `swirl` the dust a spin drags round the feet. One flat quad a ring; FieldFx
// scales it and moves `progress` from 0 to 1 over its life.

instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float progress = 0.0;
// 0 for a whole ring; +1 or -1 for three arcs that turn (+1 the way a player
// turns over his left shoulder: anticlockwise seen from above).
instance uniform float swirl = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	// The band gets thinner as the ring grows.
	float width = mix(0.24, 0.07, progress);
	float band = 1.0 - smoothstep(0.0, width, abs(r - (1.0 - width)));
	float fade = pow(1.0 - progress, 1.5);
	// Along the way it turns: 0 at an arc's tail, 1 at its head.
	float along = fract(-sign(swirl) * atan(p.y, p.x) / TAU * 3.0 - progress * 1.5);
	float arc = along * along * (1.0 - smoothstep(0.9, 1.0, along));
	ALBEDO = tint.rgb;
	ALPHA = tint.a * band * fade * mix(1.0, arc, abs(swirl));
}
