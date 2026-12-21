shader_type canvas_item;
// World coordinates keep the moving surface continuous when scrolling.
uniform sampler2D ground : source_color, filter_linear, repeat_disable;
uniform sampler2D coast : filter_linear, repeat_disable;
uniform sampler2D channel : filter_linear, repeat_disable;
uniform vec2 origin;
uniform vec2 span;
uniform float seconds;
uniform float meadow_gain;
uniform bool enhanced;
varying vec2 map_uv;

void vertex() {
	map_uv = ((MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy-origin)/span;
}

// Same travelling gust used by the treetops and stems in landscape_motion.gd.
float wind(vec2 p, float t) {
	float phase=dot(p,vec2(.014,.006))-t*1.83;
	return sin(phase+.51*sin(p.y*.023+t*.72))*.72
		+.28*sin(dot(p,vec2(.031,-.019))-t*2.76);
}

vec3 water_light(vec3 base, vec2 p, vec2 extent, vec2 flags, float t) {
	float wet=smoothstep(.015,.13,base.b-base.r)*smoothstep(.01,.11,base.g-base.r)*smoothstep(.015,.33,flags.r);
	float river=smoothstep(.08,.8,flags.g);
	vec2 profile=texture(channel,vec2(.5,map_uv.y)).rg;
	float across=p.x-dot(profile,vec2(255.,1.))*32.;
	// The waves are advected in channel coordinates. The base painting and
	// shoreline stay fixed. Lake ripples have no downstream translation.
	float downstream=p.y-31.*t;
	vec2 q=vec2(across+3.5*sin(downstream*.055+across*.09),downstream);
	vec2 pool=p+vec2(3.*sin(t*.42+p.y*.058),2.*cos(t*.55+p.x*.045));
	float ripple=sin(pool.y*.39-t*1.6+sin(pool.x*.13+t*.8));
	float cross_wave=cos(pool.x*.17+pool.y*.6+t*2.1+sin(pool.x*.19-t*.53));
	float stream=sin(q.x*.42+.9*sin(q.y*.085)+q.y*.073);
	float wake=sin(q.y*.28+.83*sin(q.x*.21+t*.8)+q.x*.13);
	vec2 waves=mix(vec2(ripple,cross_wave),vec2(stream,wake),river);
	vec2 offset=vec2(waves.x+.37*waves.y,waves.y-.48*waves.x)*vec2(1.53,1.04);
	vec3 water=texture(ground,map_uv+offset*wet/extent).rgb*vec3(.90,1.065,1.09);
	float glints=smoothstep(1.45,1.98,waves.x+waves.y)*(.55+.45*sin(p.x*.073+p.y*.054+t));
	float ribbon=smoothstep(.78,.995,stream)*smoothstep(.16,.95,sin(q.y*.052+q.x*.25+t*.48));
	float thread=smoothstep(.96,1.,cos(q.x*.87+.67*sin(q.y*.075)+q.y*.036));
	float light=glints*.30+river*ribbon*(.16+.31*thread);
	float foam=(1.-smoothstep(.03,.23,abs(flags.r-.57)))*smoothstep(-.28,.96,waves.x*.73+waves.y*.40);
	water+=vec3(.61,.87,.89)*light+foam*vec3(.21,.25,.21);
	return mix(base,water,wet);
}

void fragment() {
	vec4 flags=texture(coast,map_uv);
	vec3 base=texture(ground,map_uv).rgb;
	vec3 col=base;
	if(flags.b>0.0) {
		float light=dot(base,vec3(0.28,0.56,0.16));
		float worn=smoothstep(0.16,0.79,flags.b+(light-0.3)*0.65);
		vec3 soil=vec3(0.58,0.39,0.17)*(0.55+light*1.75);
		col=mix(base,soil,worn*0.87);
	}
	if(enhanced) {
		vec2 extent=vec2(textureSize(ground,0));
		vec2 p=map_uv*extent;
		if(flags.r>.01) {
			col=water_light(col,p,extent,flags.rg,seconds);
		} else if(flags.a>.01) {
			float grass=flags.a*(1.-flags.b)*meadow_gain;
			float gust=wind(p,seconds);
			float sheen=smoothstep(.22,.94,gust);
			float blades=smoothstep(.13,.42,col.g)*(.56+.44*sin(p.x*.25+p.y*.50+1.4*gust));
			col*=1.+grass*(.052*gust+sheen*blades*vec3(.18,.13,.074));
		}
	}
	COLOR=vec4(col,1.);
}
