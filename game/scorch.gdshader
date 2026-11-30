shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
uniform float charge = 0.0;
uniform float impact = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float distort = sin(a * 19.0 + r * 16.0) * 0.006 + sin(a * 7.0 - r * 8.0) * 0.009;
	float rim = exp(-59.0 * abs(r - 0.74 - distort));
	float wave = exp(-26.0 * abs(r - (0.18 + charge * 0.48) - distort));
	float halo = pow(max(0.0, 1.0-r), 2.8);
	float energy = rim * (0.24 + charge * 0.41) + wave * 0.12 + halo * (0.35 + 2.2 * impact);
	ALBEDO = mix(vec3(1.0,0.065,0.019),vec3(1.0,0.42,0.10),impact*halo);
	ALPHA = min(0.95,energy) * (1.0 - smoothstep(0.8,1.0,r));
}
