shader_type spatial;
render_mode specular_disabled;
uniform vec4 pigment : source_color;
void fragment(){
	ALBEDO=pigment.rgb;
	float rim=1.-max(dot(NORMAL,VIEW),0.);
	EMISSION=vec3(.11,.17,.2)*smoothstep(.68,.95,rim);
}
void light(){
	float nl=dot(NORMAL,LIGHT);
	float shade=.15+.6*smoothstep(.06,.14,nl)+.25*smoothstep(.68,.74,nl);
	DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*shade/PI;
}
