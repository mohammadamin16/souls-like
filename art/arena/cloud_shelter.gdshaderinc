// The northeast arc sits under a heavy cloud. Fade its footprint into the original stone.
float storm_sector(vec2 point) {
	float radius = length(point);
	float facing = dot(point / max(radius,0.001),vec2(0.8,-0.6));
	return smoothstep(0.64,0.81,facing)*smoothstep(2.0,7.0,radius);
}

// Diffuse light from the pale horizon reaches both sides of a shadowed slab.
vec3 overcast_stone(vec3 color, vec3 normal, float shelter) {
	float sky_view = 0.24 + 0.76 * max(0.0,normal.y);
	return color * vec3(0.14,0.17,0.19) * sky_view * shelter;
}
