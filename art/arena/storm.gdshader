shader_type sky;
uniform sampler2D clouds : source_color, repeat_enable, filter_linear_mipmap;

void sky() {
	vec3 d = normalize(EYEDIR);
	float u = atan(d.x,d.z)/TAU+.5;
	float elevation = asin(clamp(d.y,-1.0,1.0));
	float v = clamp(.83-elevation*.54,.006,.968);
	vec3 cloud = texture(clouds,vec2(fract(u+.70+TIME*.00013),v)).rgb;
	float lightness = dot(cloud,vec3(.21,.66,.13));
	float break_in_cloud = smoothstep(-.32,1.0,dot(d,normalize(vec3(-.56,.22,-1.0))));
	float light = pow(smoothstep(.12,.88,lightness),1.58);
	vec3 shadows = vec3(.073,.091,.112);
	vec3 highlights = mix(vec3(.62,.69,.75),vec3(.82,.75,.63),break_in_cloud*.73);
	vec3 cover = mix(shadows,highlights,light);
	float haze = 1.-smoothstep(-.04,.13,d.y);
	COLOR = mix(cover,mix(vec3(.46,.50,.54),vec3(.66,.65,.60),break_in_cloud),haze*.55);
}
