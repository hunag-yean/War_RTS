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
	vec3 flags=texture(coast,map_uv).rgb;
	vec3 base=texture(ground,map_uv).rgb;
	vec3 col=base;
	if(flags.b>0.0) {
		float light=dot(base,vec3(0.28,0.56,0.16));
		float worn=smoothstep(0.16,0.79,flags.b+(light-0.3)*0.65);
		vec3 soil=vec3(0.58,0.39,0.17)*(0.55+light*1.75);
		col=mix(base,soil,worn*0.87);
	}
	if(enhanced){
		vec2 p=map_uv*vec2(textureSize(ground,0));
		float t=seconds;
		if(flags.r>.01){
			float wet=smoothstep(.015,.13,base.b-base.r)*smoothstep(.01,.11,base.g-base.r)*smoothstep(.015,.33,flags.r);
			float river=smoothstep(.05,.55,flags.g);
			vec2 q=p-vec2(2.2,1.7)*t;
			q+=vec2(3.7*sin(p.y*.072+.1*t),5.1*sin(p.x*.049+.06*t));
			float a=sin(q.y*.34+.8*sin(q.x*.093+t)+.5*sin(p.y*.13));
			float b=sin(q.x*.16+q.y*.6+sin(q.x*.19-t*.73));
			vec2 wobble=vec2(a+.48*b,b-.52*a)*vec2(1.39,.95)/vec2(textureSize(ground,0));
			vec3 water=texture(ground,map_uv+wobble*wet).rgb;
			float drift=sin(p.y*.30+sin(p.x*.1+t*.41)-3.8*t);
			float gleam=smoothstep(1.52,1.99,mix(a,drift,river)+b)*(.5+.5*sin(q.x*.063+q.y*.047+t));
			water=water*vec3(.88,1.1,1.1)+vec3(.53,.86,.87)*gleam*.17;
			float foam=(1.-smoothstep(.02,.14,abs(flags.r-.53)))*smoothstep(.1,.9,a*.67+b*.34);
			water+=foam*vec3(.26,.26,.19);
			col=mix(col,water,wet);
		}
	}
	COLOR=vec4(col,1.);
}
