shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform bool alloy = false;
uniform bool impact = false;
uniform float opacity = 1.0;

void fragment() {
	if (opacity < 1.0 && fract(52.982 * fract(dot(floor(FRAGCOORD.xy),vec2(0.06711,0.00584)))) > opacity) {
		discard;
	}
	// The glTF enamel attribute is linear. Compatibility renders to an sRGB target.
	vec3 paint = OUTPUT_IS_SRGB ? pow(max(COLOR.rgb, vec3(0.0)),vec3(0.454545)) : COLOR.rgb;
	vec3 n = normalize(NORMAL);
	float rim = pow(1.0 - abs(dot(n, VIEW)), 3.0);
	float edge = 0.0;
	if (alloy) {
		// Broad and narrow reflections keep curved plates legible on a distant unit.
		vec3 r = reflect(-VIEW,n);
		float strip = pow(max(dot(r, normalize(vec3(-0.52,0.73,0.45))),0.0),9.0);
		float band = exp(-35.0 * pow(abs(r.y + 0.03 - r.x * 0.26),2.0));
		edge = 0.31 * strip + 0.14 * band + 0.17 * rim;
		ROUGHNESS = 0.43;
		METALLIC = 0.46;
	} else {
		ROUGHNESS = 0.8;
		edge = 0.085 * rim;
	}
	ALBEDO = paint;
	EMISSION = paint * (0.045 + edge);
	if (impact) {
		ALBEDO *= vec3(1.0,0.5,0.38);
		EMISSION += vec3(0.3,0.045,0.009);
	}
}
