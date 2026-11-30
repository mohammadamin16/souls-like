shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_rough : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec3 rock_color = texture(rock,UV).rgb;
	float lum = dot(rock_color,vec3(.3,.55,.15));
	ALBEDO = mix(rock_color,vec3(lum),.54) * vec3(.55,.58,.61) * COLOR.rgb;
	ROUGHNESS = .31 + texture(stone_rough,UV).r*.66;
	NORMAL_MAP = texture(stone_normal,UV).rgb;
	NORMAL_MAP_DEPTH = .58;
}
