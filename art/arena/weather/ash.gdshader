shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
varying float heat;
varying float life;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float phase = fract(TIME * mix(.08,.19,seed.b) + seed.r);
	vec3 center = MODEL_MATRIX[3].xyz;
	center += vec3(phase*3.1,phase*1.8+sin(phase*TAU+seed.g*9.)*.29,phase*-.61);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float v = mix(.010,.032,seed.g);
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(center + v*(right*VERTEX.x + up*VERTEX.y*(1.6+seed.b)),1.0);
	heat = smoothstep(.78,.96,seed.a);
	life = smoothstep(.0,.17,phase)*(1.0-smoothstep(.55,1.,phase));
}

void fragment() {
	vec2 pos = UV*2.-1.;
	float feather = 1.0-smoothstep(.1,1.,length(pos));
	ALBEDO = mix(vec3(.51,.48,.40), vec3(1.0,.46,.13),heat);
	ALPHA = feather*life*(.26+.68*heat);
}
