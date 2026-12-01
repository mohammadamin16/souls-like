shader_type spatial;
render_mode cull_disabled;
#include "res://art/arena/cloud_shelter.gdshaderinc"
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D carving : repeat_disable, filter_linear_mipmap_anisotropic;
varying vec3 world_pos;
varying vec3 surface_n;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	surface_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 photo = texture(rock, UV).rgb;
	float mineral = dot(photo,vec3(.26,.58,.16));
	float clouds = texture(rock, UV*.27 + vec2(.14,.35)).r;
	float panel = smoothstep(.4,.8,COLOR.g);
	vec3 incised = texture(carving, UV2).rgb;
	float crest = smoothstep(.51,.77,incised.b) * panel;
	float chisel = mix(1.0, .69 + .63*incised.b, panel);
	float tool_wear = mix(.74,1.04,clouds);
	float old_gold = smoothstep(.64,.86,incised.b) * panel * (.36 + .64*mineral);
	float low_damp = mix(.69,1.0,smoothstep(-.5,3.8,world_pos.y));
	// The monument is dark weathered basalt. Mineral flecks survive on raised edges.
	vec3 basalt = mix(vec3(.19,.184,.167),vec3(.36,.335,.285),mineral);
	float bright = max(0.0,surface_n.y) * .045;
	ALBEDO = (basalt + vec3(bright)) * COLOR.r * chisel * tool_wear * low_damp;
	ALBEDO += vec3(.053,.039,.021)*old_gold + vec3(.060,.050,.034)*crest;
	// Grazing skylight on the worn cut makes the heraldry legible in deep shadow.
	float diffuse_cut = panel * max(0.0,dot(incised.rg*2.-1.,vec2(-.65,.76)));
	float ambient_cut = .032*crest + .027*diffuse_cut;
	vec2 grain = texture(stone_normal, UV).xy*2.0-1.0;
	vec2 cut = (incised.xy*2.0-1.0) * panel;
	vec3 n = normalize(vec3(grain*.36 + cut*1.04, 1.0));
	NORMAL_MAP = .5 + n*.5;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = .68 + .24*texture(stone_rough,UV).r;
	SPECULAR = .24;
	float shelter = storm_sector(world_pos.xz);
	vec3 ambient_stone = overcast_stone(ALBEDO,surface_n,shelter);
	ALBEDO *= mix(vec3(1.0),vec3(.76,.81,.86),shelter);
	float fire = smoothstep(.10,.91,COLOR.b);
	float flutter = .95 + .05*sin(TIME*3.3+world_pos.x);
	EMISSION = vec3(.63,.14,.024)*pow(fire,1.6)*flutter + vec3(1.0,.88,.68)*ambient_cut + ambient_stone;
}
