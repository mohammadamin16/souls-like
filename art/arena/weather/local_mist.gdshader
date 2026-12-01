shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, fog_disabled;

uniform sampler3D density_field : repeat_enable, filter_linear_mipmap;
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float extinction = 0.12;
uniform float seed = 0.0;
uniform float veil = 0.0;
uniform vec3 strike_position = vec3(0.0);
uniform float strike_energy = 0.0;
varying vec3 local_camera;
varying vec3 local_exit;
varying vec3 world_exit;

void vertex() {
	local_camera = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD,1.0)).xyz;
	local_exit = VERTEX;
	world_exit = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec3 world_ray = normalize(world_exit - CAMERA_POSITION_WORLD);
	vec3 local_ray = (local_exit - local_camera) / max(length(world_exit - CAMERA_POSITION_WORLD),0.001);
	// The volume is a unit ellipsoid inside the back faces of the box. Intersect
	// analytically, including for cameras already inside a drifting bank.
	float a = dot(local_ray,local_ray);
	float b = dot(local_camera,local_ray);
	float c = dot(local_camera,local_camera)-1.0;
	float discriminant = b*b - a*c;
	if (discriminant <= 0.0) { discard; }
	float s = sqrt(discriminant);
	float entry = max(0.0,(-b-s)/a);
	float exit_distance = (-b+s)/a;

	float depth = textureLod(opaque_depth,SCREEN_UV,0.0).r;
	vec4 ndc = vec4(SCREEN_UV*2.0-1.0,mix(CLIP_SPACE_FAR,1.0,depth),1.0);
	vec4 view_depth = INV_PROJECTION_MATRIX*ndc;
	float opaque_distance = length(view_depth.xyz/max(0.00001,view_depth.w));
	exit_distance = min(exit_distance,opaque_distance);
	if (entry >= exit_distance) { discard; }

	float step_size = (exit_distance-entry)/12.0;
	vec3 color_sum = vec3(0.0);
	float transmittance = 1.0;
	vec3 advect = vec3(-.24,.035,.075)*TIME;
	vec3 offset = vec3(seed,seed*.71,seed*.37);
	for (int i=0; i<12; i++) {
		float dist = entry + (float(i)+.50)*step_size;
		vec3 p = CAMERA_POSITION_WORLD + world_ray*dist;
		vec3 q = local_camera + local_ray*dist;
		vec3 wind_space = p + advect;
		vec3 uv = wind_space*.028 + offset;
		float broad = textureLod(density_field,uv,0.0).r;
		// Bend successive scales of isotropic noise around the broad eddies.
		vec3 displacement = (broad-.5)*vec3(.13,-.22,.09);
		float curl = textureLod(density_field,wind_space*.066 + offset.zxy + displacement,0.3).r;
		float vapor = broad*.62 + curl*.38;
		float silhouette = 1.0 - dot(q,q) + (vapor-.52)*.80;
		float envelope = smoothstep(.02,.55,silhouette);
		float body = smoothstep(.31,.75,vapor + .13*(.35-q.y));
		float pools = smoothstep(.29,.72,vapor + .07*(.2-q.y));
		float density = envelope * mix(body,pools,veil);
		float intercepted = 1.0-exp(-max(0.0,density)*extinction*step_size);
		float bright = clamp(.39 + q.y*.24 + vapor*.36,0.,1.);
		vec3 color = mix(vec3(.235,.248,.246),vec3(.60,.595,.55),bright);
		vec3 to_flash = p - (strike_position+vec3(0.,1.2,0.));
		float d2 = dot(to_flash,to_flash);
		float scattering = strike_energy * (1.0-smoothstep(40.,225.,d2)) / (1.0+d2*.027);
		color += vec3(1.7,.46,.17)*scattering*(.8 + .4*bright);
		color_sum += transmittance*intercepted*color;
		transmittance *= 1.0-intercepted;
	}
	ALPHA = 1.0-transmittance;
	ALBEDO = color_sum/max(ALPHA,0.0001);
}
