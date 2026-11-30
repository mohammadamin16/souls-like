shader_type spatial;
render_mode cull_disabled;

uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_rough : repeat_enable, filter_linear_mipmap;
uniform sampler2D fracture : repeat_enable, filter_linear_mipmap_anisotropic;
// RG records chisel slopes, B the raised relief, A the soot caught in undercuts.
uniform sampler2D carving : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 floor_pos;

void vertex() {
	floor_pos = VERTEX.xz;
}

float seed(vec2 id) {
	vec3 q = fract(vec3(id.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

void fragment() {
	vec2 p = floor_pos;
	float radius = max(.001,length(p));
	if (radius>34.75) { discard; }
	vec2 radial = p/radius;
	vec2 along = vec2(-radial.y,radial.x);
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	float theta = atan(p.y,p.x)/TAU+.5;
	vec2 patch_uv = p*.165;
	float weather = texture(fracture,patch_uv).r;
	float pits = texture(fracture,p*.79+.261).r;
	float scale = texture(fracture,p*2.18-.517).r;
	// Different beds have different depths and staggered end joints. Broken edges
	// widen locally where a flake has been lost, revealing the rough mortar.
	float eccentric = (weather-.5)*.039+(pits-.5)*.015;
	float r = radius+eccentric;
	float bay = floor((r+.83)/6.98);
	float sub = mod(r+.83,6.98);
	float lo=0.0, hi=1.27, index=0.0;
	if(sub>=5.44) { lo=5.44; hi=6.98; index=4.0; }
	else if(sub>=3.47) { lo=3.47; hi=5.44; index=3.0; }
	else if(sub>=2.58) { lo=2.58; hi=3.47; index=2.0; }
	else if(sub>=1.27) { lo=1.27; hi=2.58; index=1.0; }
	float mid = r + .5*(lo+hi)-sub;
	float key = bay*5.+index;
	float block_len = mix(1.62,3.12,seed(vec2(key,12.4)));
	float tiles = max(3.0, floor(TAU*max(.3,mid)/block_len+.5));
	float length_m = max(.55,TAU*max(.13,mid)/tiles);
	float offset = seed(vec2(key,2.1));
	float polar_x = theta*tiles+offset;
	float segment = floor(polar_x);
	vec2 id = vec2(key, mod(segment,tiles));
	float rand = seed(id+23.7);
	float rand2 = seed(id+3.19);
	float radial_local = sub-.5*(lo+hi);
	float sx = (fract(polar_x)-.5)*length_m;
	float end_gap = length_m*.5-abs(sx);
	float bed_gap = .5*(hi-lo)-abs(radial_local);
	float joint = min(bed_gap,end_gap);
	vec2 inward = end_gap<bed_gap ? -sign(sx)*along : -sign(radial_local)*radial;
	float broken = pow(clamp((.54-pits)*2.55,0.,1.),2.)*.13 + max(.0,.42-scale)*.065;
	float bevel = joint - broken;
	// Integrate the trench across the footprint instead of toggling a hard edge
	// at grazing angles. The projected span along a joint differs from across it.
	float footprint = max(length(dx),length(dy));
	float projected = abs(dot(dx,inward))+abs(dot(dy,inward));
	float aa = max(.003,projected*.50);
	float ara = min(.23,aa)+.003;
	float lip = smoothstep(.018-ara,.073+ara,bevel);
	float bed_width = .026+broken;
	float covered = max(0.,min(joint+aa,bed_width)-max(joint-aa,-bed_width));
	float dust = clamp(covered/(2.*aa),0.,1.);
	float resolved_edge = 1.-smoothstep(.035,.24,projected);
	float bevel_slope = (1.-smoothstep(.056,.091,bevel))*smoothstep(.003,.026,bevel);
	vec2 slope = inward*bevel_slope*(.43+.35*(1.-scale))*resolved_edge;

	float rotation = floor(rand2*4.)*PI*.5+.11*(rand-.5);
	vec2 cs = vec2(cos(rotation),sin(rotation));
	mat2 twist = mat2(vec2(cs.x,cs.y),vec2(-cs.y,cs.x));
	vec2 uv = (twist*p)*.36 + vec2(rand,rand2)*7.;
	vec2 du = twist*dx*.36;
	vec2 dv = twist*dy*.36;
	vec4 geology = textureGrad(fracture,uv,du,dv);
	vec3 grit = textureGrad(rock,uv*1.94,du*1.94,dv*1.94).rgb;
	vec2 pore = textureGrad(stone_normal,uv*1.94,du*1.94,dv*1.94).rg-.5;
	vec2 rock_slope = vec2(.5-geology.g,geology.b-.5)*.91 + vec2(-pore.x,pore.y)*.22;
	slope += transpose(twist)*rock_slope*lip;
	float granularity = dot(grit,vec3(.27,.56,.17));
	float pigment = .67+.58*geology.r+.37*(granularity-.28);
	vec3 basalt = mix(vec3(.131,.126,.122),vec3(.198,.183,.162),rand*.76+weather*.24);
	basalt *= pigment*(.80+.37*geology.a);
	float patina = smoothstep(.16,.69,weather)*smoothstep(.37,.68,geology.r);
	basalt = mix(basalt,basalt*vec3(.89,.97,1.065)+vec3(.006,.008,.010),patina*.52);
	vec3 exposed = vec3(.184,.173,.154)*(.79+.39*scale);
	vec3 stone = mix(exposed,basalt,lip);
	float material_rough = textureGrad(stone_rough,uv*1.15,du*1.15,dv*1.15).r;
	float damp = smoothstep(.56,.75,weather*.73+.27*(1.-granularity));
	float rough = clamp(.69+.16*material_rough-damp*.27,.46,.91);
	stone *= mix(vec3(1.),vec3(.69,.73,.78),damp*.78);

	if(index==0.0 && mid>1.) {
		float motif_count = max(4.,floor(TAU*max(1.,mid)/2.59+.5));
		float pitch = motif_count/(TAU*max(1.,mid));
		float variation = mod(bay+1.,2.);
		float local_v = clamp(sub/(hi-lo),.005,.995);
		vec2 motif_uv = vec2(theta*motif_count+bay*.13,(1.-local_v+variation)*.5);
		vec2 motif_dx = vec2(dot(dx,along)*pitch,-dot(dx,radial)*.5/(hi-lo));
		vec2 motif_dy = vec2(dot(dy,along)*pitch,-dot(dy,radial)*.5/(hi-lo));
		// Follow the pocket under the viewing ray as the camera lowers to sword height.
		vec2 ray = (CAMERA_POSITION_WORLD.xz-p)/max(1.,CAMERA_POSITION_WORLD.y);
		ray /= max(1.,length(ray)*.35);
		vec2 parallax = vec2(dot(ray,along)*pitch,-dot(ray,radial)*.5/(hi-lo));
		vec4 cut = textureGrad(carving,motif_uv,motif_dx,motif_dy);
		float pocket = min(.0,(cut.b-.66)*.047);
		cut = textureGrad(carving,motif_uv+parallax*pocket,motif_dx,motif_dy);
		float worn = smoothstep(.16,.57,pits*.32+geology.r*.68);
		float remains = lip*(.17+.83*worn);
		vec2 trace = (cut.rg-.5)/.24;
		slope += (along*trace.x-radial*trace.y)*remains*(.86-.38*smoothstep(.02,.17,footprint));
		float relief = cut.b;
		vec3 recess = basalt*vec3(.52,.48,.46);
		vec3 high = basalt*vec3(1.52,1.36,1.14);
		vec3 worked = mix(recess,high,clamp(relief*1.35,0.,1.))*(1.-cut.a*.65);
		stone = mix(stone,worked,remains);
		rough -= cut.b*remains*.10;
	} else if(index==3.0 && rand>.30) {
		// Broad slabs occasionally carry a recessed double frame, like worn tomb lids.
		float border = min(end_gap,bed_gap*.92);
		float groove0 = exp(-pow(abs(border-.163)/.025,2.));
		float groove1 = exp(-pow(abs(border-.231)/.013,2.));
		float frame = (groove0*.75+groove1*.47)*smoothstep(.20,.61,geology.r)*resolved_edge;
		stone *= 1.-frame*.57;
		slope += inward*frame*clamp((border-.163)*19.,-.72,.72);
	}
	// Small embedded chips break up the shadowed dark beds between stones.
	vec2 grain_pos = p*19.2;
	vec2 cell = floor(grain_pos);
	vec2 crumb = fract(grain_pos)-vec2(.30+.39*seed(cell),.28+.38*seed(cell+3.));
	float grit_detail = 1.-smoothstep(.014,.057,footprint);
	float gravel = mix(.16,(1.-smoothstep(.12,.45,length(crumb*vec2(1.17,.82))))*seed(cell+13.),grit_detail);
	vec3 packing = vec3(.055,.045,.037)*(.66+.66*granularity)+vec3(.089,.075,.059)*gravel;
	ALBEDO = mix(stone,packing,dust*.96);
	ROUGHNESS = mix(rough,.94,dust);
	ROUGHNESS = mix(ROUGHNESS,max(.72,ROUGHNESS),smoothstep(.04,.22,footprint));
	SPECULAR = mix(.34,.45,damp);
	AO = mix(1.,.62,dust)*(.82+.18*geology.a);
	vec2 relief_slope = mix(slope,crumb*.34*gravel*grit_detail,dust*.85);
	NORMAL = normalize(mat3(VIEW_MATRIX)*vec3(-relief_slope.x,1.,-relief_slope.y));
}
