shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler3D density_field : repeat_enable, filter_linear_mipmap;
uniform sampler2D turbulence : repeat_enable, filter_linear_mipmap;
uniform float layer = 0.0;
uniform float opacity = 0.8;
uniform vec3 strike_position = vec3(0.0);
uniform float strike_energy = 0.0;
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
	// Open an irregular break in the rings where the eastern banks have actual
	// thickness. Keep a soft, distant horizon visible between the local pockets.
	float sector = smoothstep(.70,.87,dot(normalize(world.xz),vec2(.8,-.6)));
	float recess = sector * (1.0-.21*layer);
	float drift3d = textureLod(density_field,world*.028+vec3(-t*.004,layer*.11,t*.002),0.).r;
	billow = mix(billow,drift3d,sector);
	detail = mix(detail,drift3d,sector);
	soft = mix(soft,drift3d,sector);
	ceiling = mix(ceiling,.5 + layer*1.5 + (drift3d-.30)*6.3,sector);
	float body = 1. - smoothstep(ceiling-4.2,ceiling+0.85*detail,world.y);
	float below = smoothstep(-7.,-3.,world.y);
	float thickness = clamp(0.25 + 0.45*soft + 0.48*billow + 0.15*detail,0.,1.);
	float range_fade = smoothstep(5.0,17.0,distance(CAMERA_POSITION_WORLD,world));
	float source = max(0.0,dot(normalize(world.xz),normalize(vec2(.46,-1.0))));
	vec3 dark = vec3(.218,.219,.202);
	vec3 lit = mix(vec3(.54,.535,.49),vec3(.65,.604,.498),pow(source,3.0));
	float rim = smoothstep(.12,.94,.19+billow*.50+detail*.27+world.y*.029);
	ALBEDO = mix(dark,lit,rim);
	vec3 d = world - (strike_position + vec3(0.,1.3,0.));
	float d2 = dot(d,d);
	float glint = strike_energy * (1.0 - smoothstep(30.,380.,d2)) / (1.0+d2*.043);
	ALBEDO += vec3(.94,.22,.07)*glint;
	ALPHA = opacity * range_fade * below * body * thickness * (1.0-.90*recess);
}
