shader_type spatial;
render_mode cull_disabled;

// The fine mottling follows each articulated part as it turns, including jaw and talons.
varying vec3 hide_position;
varying vec3 hide_normal;

void vertex() {
	hide_position = VERTEX;
	hide_normal = NORMAL;
}

float hash_cells(vec3 point) {
	point = fract(point * 0.1031);
	point += dot(point, point.yzx + 33.33);
	return fract((point.x + point.y) * point.z);
}

float stone_noise(vec3 point) {
	vec3 cell = floor(point);
	vec3 u = fract(point);
	u = u * u * (3.0 - 2.0 * u);
	return mix(
		mix(mix(hash_cells(cell), hash_cells(cell + vec3(1,0,0)), u.x),
			mix(hash_cells(cell + vec3(0,1,0)), hash_cells(cell + vec3(1,1,0)), u.x), u.y),
		mix(mix(hash_cells(cell + vec3(0,0,1)), hash_cells(cell + vec3(1,0,1)), u.x),
			mix(hash_cells(cell + vec3(0,1,1)), hash_cells(cell + vec3(1,1,1)), u.x), u.y), u.z);
}

// The separation between the closest two cells gives the fine scale creases.
float scales(vec2 point) {
	vec2 id = floor(point);
	vec2 q = fract(point);
	float first = 6.0;
	float second = 6.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 off = vec2(float(x), float(y));
			vec2 cell = id + off;
			vec2 center = 0.21 + 0.58 * vec2(hash_cells(vec3(cell, 2.1)), hash_cells(vec3(cell, 5.4)));
			vec2 d = off + center - q;
			float distance2 = dot(d,d);
			second = min(second, max(distance2, first));
			first = min(first, distance2);
		}
	}
	return smoothstep(0.025, 0.19, second-first);
}

void fragment() {
	float mineral = stone_noise(hide_position * 2.2);
	float grain = stone_noise(hide_position * 19.0 + mineral);
	vec3 axis = abs(normalize(hide_normal));
	vec2 patch;
	if (axis.z > axis.x && axis.z > axis.y) {
		patch = hide_position.xy;
	} else if (axis.x > axis.y) {
		patch = hide_position.zy;
	} else {
		patch = hide_position.xz;
	}
	float relief = scales(patch * vec2(6.8, 10.8) + mineral * 1.1);
	float detail = 1.0-smoothstep(0.014,0.09,length(fwidth(patch)));
	float value = 0.67 + 0.34 * mineral + 0.24 * grain + 0.25 * mix(0.60, relief, detail);
	vec3 base = COLOR.rgb;
	if (OUTPUT_IS_SRGB) {
		base = pow(max(base,vec3(0.0)),vec3(0.73));
	}
	ALBEDO = base * value;
	ROUGHNESS = 0.66 + 0.23 * mineral + 0.08 * (1.0-relief);
	METALLIC = 0.11;
	SPECULAR = 0.38;
}
