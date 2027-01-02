shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform float strength = .4;
void fragment(){
	vec2 p = UV-.5;
	float a = 1.-smoothstep(.001,.24,dot(p,p));
	ALBEDO = vec3(.034,.026,.079);
	ALPHA = strength*a*a;
}
