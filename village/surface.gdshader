shader_type canvas_item;
// Sample the single map bake across all TileMapLayer quadrants. No screen reads.
uniform sampler2D ground : source_color, filter_linear, repeat_disable;
uniform sampler2D coast : filter_linear, repeat_disable;
uniform vec2 origin;
uniform vec2 span;
uniform float seconds;
uniform bool enhanced;
varying vec2 map_uv;
void vertex() {
	map_uv = ((MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy-origin)/span;
}
void fragment() {
	vec2 flags=texture(coast,map_uv).rg;
	vec3 base=texture(ground,map_uv).rgb;
	vec3 col=base;
	if(enhanced){
		vec2 p=map_uv*vec2(2048.,1536.);
		float t=seconds;
		// Feather small patches of cloud shadow drifting over the grass.
		float cloud=sin(p.x*.008+p.y*.004+t*.19)+cos(p.y*.013-p.x*.003+t*.15)
		           +.56*sin(p.y*.024+p.x*.015+t*.27);
		float shade=smoothstep(-.32,2.2,cloud);
		col*=mix(vec3(1.035,1.012,.97),vec3(.78,.86,.97),shade);
		if(flags.r>.01){
			float wet=smoothstep(.015,.13,base.b-base.r)*smoothstep(.01,.11,base.g-base.r)*smoothstep(.015,.33,flags.r);
			float river=smoothstep(.05,.55,flags.g);
			vec2 q=p-vec2(2.2,1.7)*t;
			q+=vec2(3.7*sin(p.y*.072+.1*t),5.1*sin(p.x*.049+.06*t));
			float a=sin(q.y*.34+.8*sin(q.x*.093+t)+.5*sin(p.y*.13));
			float b=sin(q.x*.16+q.y*.6+sin(q.x*.19-t*.73));
			vec2 wobble=vec2(a+.48*b,b-.52*a)*vec2(.00068,.00062);
			vec3 water=texture(ground,map_uv+wobble*wet).rgb;
			float drift=sin(p.y*.30+sin(p.x*.1+t*.41)-3.8*t);
			float gleam=smoothstep(1.52,1.99,mix(a,drift,river)+b)*(.5+.5*sin(q.x*.063+q.y*.047+t));
			water=water*vec3(.88,1.1,1.1)+vec3(.53,.86,.87)*gleam*.48;
			col=mix(col,water,wet);
		}
	}
	COLOR=vec4(col,1.);
}
