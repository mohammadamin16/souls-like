shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
varying float phase;

void vertex() {
	vec3 position_world = MODEL_MATRIX[3].xyz;
	phase = dot(position_world.xz,vec2(3.31, 4.75));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(position_world,1.0));
}

float tongue(vec2 p,float h,float width,float offset,float curl,float t) {
	float y=clamp(p.y/h,0.0,1.0);
	float spine=offset+curl*sin(3.8*y+t)*y+0.044*y*y;
	float breadth=width*pow(max(0.,sin(3.14159*pow(y,0.70))),0.88);
	float d=abs(p.x-spine)-breadth;
	return (1.-smoothstep(-.004,.010,d))*smoothstep(-.01,.028,p.y)*(1.-smoothstep(h-.017,h,p.y));
}

void fragment() {
	vec2 p=vec2((UV.x-.5)*.90,(1.-UV.y)*.90-.22);
	float t=TIME*4.2+phase;
	float flutter=.90+.07*sin(t*1.78)+.05*sin(t*2.41);
	float main_flame=tongue(p,.33*flutter,.058,-.012,.051,t*.74);
	float low_flame=tongue(p,.204+.018*sin(t),.050,.060,.026,t+1.4);
	float core=tongue(p,.187*flutter,.038,-.006,.020,t*.87);
	float h=clamp(p.y/.32,0.,1.);
	vec3 fire=mix(vec3(1.0,.49,.10),vec3(.91,.18,.028),h)*main_flame+
		vec3(.82,.25,.040)*low_flame+vec3(.55,.44,.22)*core;
	// Soft spill near the bowl, with most of its energy concentrated at the flame root.
	vec2 halo=vec2(p.x/.16,(p.y-.047)/.108);
	float glow=exp(-dot(halo,halo)*1.75)*.16;
	ALBEDO=fire + vec3(.84,.29,.05)*glow;
	ALPHA=clamp(max(max(main_flame*.83,low_flame*.7),glow*3.2),0.,1.);
}
