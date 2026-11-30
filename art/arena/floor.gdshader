shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_rough : repeat_enable, filter_linear_mipmap;
varying vec2 floor_pos;

void vertex() {
	floor_pos = VERTEX.xz;
}
float hash21(vec2 k) {
	return fract(sin(dot(k,vec2(127.1,311.7))) * 43758.5453);
}
float cut(float distance_to_line, float width) {
	float aa = max(0.002, fwidth(distance_to_line)*0.66);
	return 1.0 - smoothstep(width-aa, width+aa, abs(distance_to_line));
}
void fragment() {
	vec2 p = floor_pos;
	float r = length(p);
	if (r > 34.75) { discard; }
	float a = atan(p.y, p.x);
	float polar = a / TAU + 0.5;
	float course_width = 1.14;
	float row = floor(r/course_width);
	float radius_middle = (row + 0.5) * course_width;
	float count = max(3.0, floor(TAU * radius_middle / 2.42));
	vec2 raw_uv = p * .286;
	float chip = texture(rock, raw_uv*2.75).r;
	float wear = texture(rock,raw_uv*.23 + vec2(.3, .65)).r;
	float radial = mod(r,course_width);
	float tile = polar * count + 0.37 * mod(row,2.0) + .27*sin(row);
	float seam_angle = min(fract(tile),1.0-fract(tile))*TAU*radius_middle/count;
	float seam_rad = min(radial,course_width-radial);
	float seam = min(seam_angle, seam_rad) - 0.025*(chip-.34);
	float fade = max(.005, min(.08, fwidth(r)));
	float bed = smoothstep(.011-fade,.034+fade,seam);
	float rim = 1.0 - smoothstep(.024,.071+fade,seam);
	vec2 id = vec2(row,mod(floor(tile),count));
	float variation = hash21(id);
	vec2 uv = raw_uv + vec2(variation*3.0, hash21(id+2.0));
	vec3 source = texture(rock,uv).rgb;
	float lum = dot(source,vec3(.28,.56,.16));
	vec3 granite = mix(source,vec3(lum),.73) * vec3(.76,.82,.87);
	granite *= (.43 + variation*.27) * (.87 + .26*wear);
	float damp = smoothstep(.24,.52,texture(rock, raw_uv*.32+vec2(.6,.29)).r);
	granite *= mix(vec3(.66,.72,.76),vec3(1.0),damp);
	granite = mix(granite, granite*1.16 + vec3(.013,.009,.006), rim);
	granite = mix(granite*.20, granite, bed);

	// Twin worn bronze fillets around wide bands of incised interlocking leaves.
	float band_r = mod(r+2.50,6.84)-3.42;
	float frame = max(cut(abs(band_r)-.47,.023),cut(abs(band_r)-.405,.012));
	float engrave = 0.0;
	if(abs(band_r)<.345) {
		float leaf_count = max(8.0, floor(TAU*max(1.0,r-band_r)/1.26+.5));
		float wave = sin(polar*leaf_count*TAU);
		engrave = max(cut(band_r - .265*wave, .022),cut(band_r+.265*wave,.022));
		engrave = max(engrave,cut(abs(band_r)-.321,.016));
	}
	float inlay = max(frame,engrave*.72) * smoothstep(.055,.32,chip) * (.49+.51*bed);
	vec3 bronze = vec3(.22,.152,.07) * (.40+chip*1.2);
	ALBEDO = mix(granite, bronze, inlay*.8);
	METALLIC = inlay*.31;
	ROUGHNESS = clamp(texture(stone_rough,uv).r*.62+.21-inlay*.1+damp*.07,.42,.99);
	NORMAL_MAP = texture(stone_normal,uv).rgb;
	NORMAL_MAP_DEPTH = .48;
}
