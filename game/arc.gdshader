shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float core = exp(-x*x*175.0);
	float inner = exp(-x*x*24.0);
	float outer = exp(-x*x*4.0);
	ALBEDO = vec3(1.0, 0.10 + 0.46*inner + 0.43*core, 0.035 + 0.22*inner + 0.68*core);
	ALPHA = clamp(core + inner*0.60 + outer*0.34,0.0,1.0);
}
