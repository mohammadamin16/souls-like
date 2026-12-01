shader_type sky;

// R and G hold independently exposed photographic hemispheres. The two halves
// of B hold prelit radiance and optical coverage for the low bank of billows.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float flash_energy : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_direction = vec3(0.35, 0.20, -0.9);

void sky() {
	vec3 direction = normalize(EYEDIR);
	float longitude = atan(direction.x, direction.z) / TAU + 0.5;
	float elevation = asin(clamp(direction.y, -1.0, 1.0));
	float drift = AT_CUBEMAP_PASS ? 0.0 : TIME;
	// At the antimeridian a pair of neighboring pixels jumps from U=1 to U=0.
	// An implicit derivative there picks the atlas's coarsest mip for one column.
	float level = AT_CUBEMAP_PASS ? 4.0 : 0.0;
	float ceiling_v = clamp(0.81 - elevation * 0.65, 0.018, 0.827);
	float bank_v = clamp(0.885 - elevation * 0.98, 0.018, 0.94);
	vec2 bank_uv = vec2(longitude + 0.494 - drift * 0.00016, bank_v);
	float ceiling = textureLod(clouds, vec2(longitude + 0.682 + drift * 0.000055, ceiling_v), level).r;
	float bank = textureLod(clouds, bank_uv, level).g;
	float bank_edge = textureLod(clouds, vec2(bank_uv.x + 0.003, clamp(bank_v - 0.027, 0.018, 0.94)), level).g;

	vec3 light_direction = normalize(vec3(0.41, 0.20, -1.0));
	float opening = pow(max(0.0, dot(direction, light_direction)), 51.0);
	float lit_ceiling = smoothstep(0.55, 0.94, ceiling) * mix(0.46, 1.0, opening);
	float body = smoothstep(0.35, 0.82, ceiling) * mix(0.61, 1.0, smoothstep(0.20, 0.79, bank));
	vec3 storm = mix(vec3(0.059, 0.069, 0.065), vec3(0.34, 0.327, 0.253), body);
	storm = mix(storm, vec3(0.66, 0.606, 0.477), lit_ceiling * 0.67);
	storm *= mix(1.0, 0.74, smoothstep(0.22, 0.80, elevation));

	float rim = smoothstep(0.14, 0.76, bank) * mix(0.56, 1.0, smoothstep(-0.18, 0.14, bank - bank_edge));
	vec3 lower_cloud = mix(vec3(0.146, 0.151, 0.143), vec3(0.56, 0.53, 0.443), smoothstep(0.18, 0.90, bank));
	lower_cloud = mix(lower_cloud, vec3(0.71, 0.654, 0.509), rim * opening * 0.37);
	float low_layer = (1.0 - smoothstep(0.13, 0.67, elevation)) * mix(1.0, 0.75, opening);
	storm = mix(storm, lower_cloud, low_layer * mix(0.75, 0.39, opening));
	float scud = (1.0 - smoothstep(0.14, 0.74, bank)) * (1.0 - smoothstep(0.24, 0.63, elevation));
	vec3 smoke = mix(vec3(0.085, 0.095, 0.090), vec3(0.48, 0.470, 0.414), smoothstep(0.12, 0.63, bank));
	smoke = mix(smoke, vec3(0.665, 0.647, 0.551), smoothstep(-0.07, 0.26, bank_edge - bank) * 0.5 * mix(0.43, 1.0, opening));
	storm = mix(storm, smoke, scud * mix(0.52, 0.96, opening));

	vec2 billow_uv = vec2(longitude + 0.013 - drift * 0.000095, 0.0035 + clamp((0.392 - elevation) / 0.484, 0.0, 1.0) * 0.493);
	float sunlit = textureLod(clouds, billow_uv, level).b;
	float coverage = textureLod(clouds, billow_uv + vec2(0.0, 0.5), level).b;
	vec3 billow = mix(vec3(0.113, 0.122, 0.117), vec3(0.686, 0.664, 0.597), pow(sunlit, 1.29));
	storm = mix(storm, billow, coverage * mix(0.60, 0.90, opening) * (1.0 - smoothstep(0.34, 0.39, elevation)));
	storm = mix(storm, vec3(0.447, 0.433, 0.365), (1.0 - smoothstep(-0.12, 0.095, elevation)) * 0.65);
	storm = mix(storm, vec3(0.14, 0.146, 0.128), smoothstep(1.24, 1.55, elevation));
	storm = mix(storm, vec3(0.33, 0.325, 0.29), 1.0 - smoothstep(-0.29, -0.10, elevation));
	// Cooler light below the cloud shelf gives the covered quarter a pale horizon.
	float northeast = smoothstep(0.66,0.87,dot(direction.xz,vec2(.8,-.6)));
	float shelf = northeast*(1.0-smoothstep(.06,.57,elevation));
	float horizon_light = .20+.40*(1.0-smoothstep(.025,.24,elevation));
	storm = mix(storm,vec3(dot(storm,vec3(.27,.58,.15)))*vec3(.98,1.01,1.045) +
		vec3(.048,.052,.054)*horizon_light, shelf*.87);
	// Only the patch surrounding the distant strike catches its reflected light.
	vec3 flash_normal = flash_direction / max(length(flash_direction), 0.001);
	float angle_cos = dot(direction, flash_normal);
	float halo = smoothstep(0.940, 0.998, angle_cos);
	float cloud_scatter = 0.30 + 0.40 * body + 0.30 * coverage * sunlit;
	storm += vec3(0.31, 0.264, 0.183) * clamp(flash_energy, 0.0, 1.0) * halo * cloud_scatter;
	COLOR = storm;
}
