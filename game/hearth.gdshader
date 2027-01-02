shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

// A shallow halo on the wick, occluded by normal opaque geometry.
void vertex(){
	float scale_x = length(MODEL_MATRIX[0].xyz);
	vec4 origin = VIEW_MATRIX*MODEL_MATRIX[3];
	POSITION = PROJECTION_MATRIX*vec4(origin.xyz+VERTEX*scale_x,1.);
}
void fragment(){
	vec2 d = (UV-.5)*vec2(2.3,1.98);
	float r = dot(d,d);
	float falloff = pow(max(0.,1.-r),3.);
	ALBEDO = vec3(.97,.335,.051);
	ALPHA = falloff*(.255+.04*sin(TIME*13.))+.16*exp(-18.*r);
}
