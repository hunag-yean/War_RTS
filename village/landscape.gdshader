shader_type canvas_item;
render_mode unshaded;

// The uncompressed control texture stores water, trails, meadow variation and forest edges.
uniform int biome=0;
uniform sampler2D cells : filter_linear, repeat_disable;
uniform sampler2D meadow : source_color, filter_linear, repeat_disable;
uniform sampler2D detail : source_color, filter_linear, repeat_disable;

vec2 fold(vec2 v) {
	return 1.0 - abs(fract(v*.5)*2.0-1.0);
}
vec3 patch(sampler2D sheet, vec2 p, vec4 bounds) {
	return texture(sheet, bounds.xy + bounds.zw*fold(p)).rgb;
}
vec4 field(vec2 cell) {
	return texture(cells,cell/vec2(textureSize(cells,0)));
}
void fragment() {
	vec2 extent=vec2(textureSize(cells,0));
	vec2 q=UV*extent;
	vec2 ripple=vec2(sin(q.y*1.7+q.x*.61)+sin(q.x*4.1-q.y*3.3)*.38,
	                 sin(q.x*2.1-q.y*.59)+cos(q.y*3.3+q.x*3.2)*.36);
	vec2 p=q+ripple*.16;
	vec3 blades=patch(meadow, p*vec2(.088,.147), vec4(.305,.143,.269,.218));
	vec3 flowers=patch(detail, (p+ripple*.12)*vec2(.091,.154), vec4(.105,.122,.229,.277));
	vec3 moss=patch(detail, (q+ripple*.08)*vec2(.113,.12), vec4(.765,.104,.19,.307));
	vec2 at=p+(blades.rg-.47)*.29;
	vec4 core=field(at);
	vec4 wide=(field(at+vec2(.68,0.))+field(at-vec2(.68,0.))+
	           field(at+vec2(0.,.68))+field(at-vec2(0.,.68)))*.25;
	vec4 f=mix(core,wide,.55);
	float fertility=smoothstep(.1,.83,f.b);
	vec3 turf=mix(moss*.97,blades, .19+.63*fertility);
	turf=mix(turf,flowers,.29)*vec3(.96,1.055,.91);
	turf*=1.0-.23*f.a;
	turf += (blades-vec3(.51,.58,.17))*.12;
	float grit=dot(flowers,vec3(.42,.5,.08));
	float dirt=smoothstep(.14,.47,f.g+(grit-.4)*.24);
	vec3 road=patch(detail, q*vec2(.18,.92),vec4(.22,.486,.154,.032));
	vec3 earth=mix(vec3(.72,.509,.286)*(.58+grit*1.24),road*vec3(1.26,1.17,1.02),.36);
	// Keep open grass subdued so unit colours remain legible at tactical zoom.
	turf=mix(vec3(.177,.364,.073),turf*vec3(.44,.75,.64),.72);
	// Sunlit grass, shadow under the canopy and two broken ruts following the trail mask.
	float meadow_light=smoothstep(.32,.73,f.b+.11*sin(q.y*.51+q.x*.17)+grit*.12);
	turf*=mix(vec3(.87,.93,1.03),vec3(1.21,1.06,.94),meadow_light);
	turf=mix(turf,turf*vec3(.66,.78,.91),smoothstep(.24,.9,f.a));
	float grooves=1.-smoothstep(.018,.095,abs(f.g-.69+.11*(grit-.4)));
	float tread=grooves*smoothstep(.13,.42,grit)*smoothstep(.55,.9,core.g);
	earth*=1.-.21*tread;
	vec3 col=mix(turf,earth*vec3(.84,.84,.76),dirt);
	float water=f.r+.16*(grit-.36);
	float edge=smoothstep(.04,.29,water);
	vec3 rock=patch(detail, (q+ripple*.19)*vec2(.34,.82),vec4(.111,.009,.083,.048));
	col=mix(col, mix(earth*.89,rock,.84), edge);
	vec3 swell=patch(detail,(p+ripple*.09)*vec2(.14,.104),vec4(.464,.045,.136,.283));
	vec3 current=patch(detail, (vec2(q.x-q.y,q.y+q.x)*.68+ripple*.15)*vec2(.122,.08),vec4(.455,.6,.127,.343));
	float shore=(field(q+vec2(1.5,.5)).r+field(q+vec2(-1.5,-.5)).r+field(q+vec2(.5,-1.5)).r+field(q+vec2(-.5,1.5)).r)*.25;
	float depth=smoothstep(.39,1.0,water*.5+shore*.43+fertility*.18);
	vec3 lake=mix(vec3(.115,.537,.48),vec3(.012,.181,.277), depth);
	lake+=vec3(.19,.26,.32)*(swell.g-.30)+swell.r*.30+current.r*.30;
	float surf=1.-smoothstep(.005,.092,abs(water-.503));
	lake+=surf*(.06+grit*.39);
	float sand=smoothstep(.19,.33,water)*(1.-smoothstep(.32,.45,water));
	col=mix(col,earth*vec3(1.06,1.09,1.13),sand*.62);
	lake+=vec3(.05,.14,.09)*(1.-depth);
	float luminance=dot(col,vec3(.28,.57,.15));
	if (biome==1) col*=vec3(.66,.85,.94);
	if (biome==2) col=mix(col,luminance*vec3(1.78,.81,.47),.74);
	if (biome==3) {
		col=mix(col,vec3(.54,.67,.74)+luminance*.76,.48+.41*smoothstep(.12,.35,luminance));
		lake=mix(lake,vec3(.44,.74,.84),.38);
	}
	if (biome==4) col=mix(col,luminance*vec3(1.48,1.22,.54),.63);
	col=mix(col,lake,smoothstep(.41,.505,water));
	float border=min(min(q.x,q.y),min(extent.x-q.x,extent.y-q.y));
	col*=.69+.31*smoothstep(0.,3.4,border);
	COLOR=vec4(col,1.);
}
