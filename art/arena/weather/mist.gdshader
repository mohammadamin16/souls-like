shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform float layer = 0.0;
uniform float opacity = 0.8;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	// The cylindrical UV has a duplicate vertex at the join, preserving mip derivatives.
	float u = UV.x;
	float t = TIME;
	vec2 drift = vec2(t*.00095,layer*.19 - t*.00033);
	vec2 uv = vec2(u*(4.0+layer),world.y*.018) + drift;
	float soft = texture(turbulence,vec2(u*2.0,world.y*.012)+drift*.62).r;
	float billow = texture(turbulence,uv + vec2(soft*.13,soft*.064)).r;
	float detail = texture(turbulence,uv*vec2(2.0,2.4)+vec2(0.32,-t*.0008)).g;
	float pockets = sin(TAU*u*3.0 + 2.3*layer);
	float ceiling = 1.7 + layer*1.5 + 4.4*soft + 3.0*billow + pockets*1.3;
	float body = 1. - smoothstep(ceiling-4.2,ceiling+0.85*detail,world.y);
	float below = smoothstep(-7.,-3.,world.y);
	float thickness = clamp(0.25 + 0.45*soft + 0.48*billow + 0.15*detail,0.,1.);
	float range_fade = smoothstep(5.0,17.0,distance(CAMERA_POSITION_WORLD,world));
	float source = max(0.0,dot(normalize(world.xz),normalize(vec2(.46,-1.0))));
	vec3 dark = vec3(.218,.219,.202);
	vec3 lit = mix(vec3(.54,.535,.49),vec3(.65,.604,.498),pow(source,3.0));
	float rim = smoothstep(.12,.94,.19+billow*.50+detail*.27+world.y*.029);
	ALBEDO = mix(dark,lit,rim);
	ALPHA = opacity * range_fade * below * body * thickness;
}
