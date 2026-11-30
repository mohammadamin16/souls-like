shader_type spatial;
render_mode cull_disabled;
varying vec3 sail_pos;

void vertex() {
	sail_pos = VERTEX;
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float field(vec2 p) {
	vec2 q = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(q), hash(q+vec2(1,0)), f.x),
		mix(hash(q+vec2(0,1)), hash(q+vec2(1,1)), f.x), f.y);
}

void fragment() {
	vec2 p = vec2(sail_pos.x, sail_pos.y + sail_pos.z * 0.83);
	float broad = field(p * 1.13);
	float grain = field(p * 12.0);
	float veins = 1.0-smoothstep(0.02,0.10,abs(field(p*2.7+2.6*broad)-0.48));
	vec3 base = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		base = pow(max(base,vec3(0.0)),vec3(0.64));
	}
	ALBEDO = base * (0.75 + 0.38 * broad + 0.13 * grain - 0.16 * veins);
	ROUGHNESS = 0.82 + 0.1*grain;
	SPECULAR = 0.35;
}
