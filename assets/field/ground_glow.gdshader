shader_type spatial;
// What is shown on the turf that is not painted on it: the line of scrimmage
// and the first-down line (a strip), and the ring under a person's player and
// the one where a pass comes down (a quad). Light, not paint: soft at its
// edges, brightest in the middle of a line or at the rim of a ring, a little
// brighter than white so that the match's glow picks it up, and never in
// shadow.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// 0 a line along the quad's v, 1 a ring.
uniform int shape = 0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 0.9;
// How much brighter than its colour the middle of it is drawn.
uniform float gain = 1.5;
// A ring: its inner and outer edge, as shares of the quad's half width.
uniform vec2 ring_edges = vec2(0.73, 0.95);
// How fast it breathes (a ring) or the light runs along it (a line), and how
// much of its brightness that is.
uniform float pulse_speed = 0.0;
uniform float pulse_depth = 0.0;
// A line: how many yards long it is, for the light that runs along it.
uniform float length_yards = 60.0;

void fragment() {
	float alpha;
	float core;
	float pulse;
	if (shape == 0) {
		float across = abs(UV.x - 0.5) * 2.0;
		// The line itself in the middle 45 % of the strip, its glow outside.
		core = 1.0 - smoothstep(0.3, 0.45, across);
		float halo = (1.0 - smoothstep(0.3, 1.0, across)) * 0.35;
		alpha = max(core, halo);
		pulse = sin(UV.y * length_yards * 0.7 - TIME * pulse_speed);
	} else {
		float r = length(UV - 0.5) * 2.0;
		float edge = fwidth(r) * 1.5 + 0.02;
		float band = smoothstep(ring_edges.x - edge, ring_edges.x + edge, r) * (1.0 - smoothstep(ring_edges.y - edge, ring_edges.y + edge, r));
		// Brightest at the rim, a faint wash inside.
		core = band * smoothstep(ring_edges.x, ring_edges.y, r);
		float wash = (1.0 - smoothstep(ring_edges.x - 0.1, ring_edges.x, r)) * 0.1 * smoothstep(0.0, ring_edges.x, r);
		float halo = (1.0 - smoothstep(ring_edges.y, 1.0, r)) * step(ring_edges.y, r) * 0.3;
		alpha = max(band, max(wash, halo));
		pulse = sin(TIME * pulse_speed);
	}
	float lit = 1.0 + pulse_depth * pulse;
	ALBEDO = tint * mix(1.0, gain, core) * lit;
	ALPHA = clamp(alpha * strength, 0.0, 1.0);
}
