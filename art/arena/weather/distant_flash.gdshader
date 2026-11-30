shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform float energy = 0.0;
uniform vec3 tint : source_color = vec3(0.97,0.80,0.52);
void fragment() {
	float x = abs(UV.x*2.0-1.0);
	float core = exp(-x*x*88.);
	float glow = exp(-x*x*5.);
	ALBEDO = mix(tint,vec3(1.0,0.95,0.81),core*0.83);
	ALPHA = energy*(core + glow*.24) * UV.y;
}
