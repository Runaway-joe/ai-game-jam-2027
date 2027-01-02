shader_type spatial;
render_mode specular_disabled;
uniform vec4 tint : source_color;
uniform vec3 hero;
uniform bool leafy = true;
varying vec3 point;
varying float tip;

void vertex(){
	vec3 seed = MODEL_MATRIX[3].xyz;
	tip = clamp(VERTEX.y+.5,0.,1.);
	if(leafy){
		float ripple = sin(5.7*VERTEX.x+seed.z)+cos(8.1*VERTEX.z-seed.x);
		VERTEX *= 1.+.087*ripple;
		VERTEX.x += .032*tip*sin(TIME*1.82+seed.z*.61+seed.x*.42+VERTEX.y);
	}
	point = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	// Fade only the portion between the lens and the player's upper body.
	// A stippled cutout preserves depth testing through overlapping crowns.
	vec3 ray = hero-CAMERA_POSITION_WORLD;
	vec3 v = point-CAMERA_POSITION_WORLD;
	float projection = dot(v,ray)/max(dot(ray,ray),.001);
	float radius = length(v-ray*clamp(projection,0.,1.));
	float nearer = 1.-smoothstep(.82,1.16,projection);
	float cut = (1.-smoothstep(.69,1.49,radius))*nearer;
	cut = max(cut,1.-smoothstep(.37,1.15,length(v)));
	float dither = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	if(cut>dither)discard;
	float stipple = sin(point.x*12.+point.z*9.)*sin(point.y*21.-point.z*15.);
	float shade = leafy ? .78+.29*tip+.105*stipple : .88+.085*sin(24.*point.x+22.*point.z+point.y);
	ALBEDO = tint.rgb*shade;
	if(leafy)EMISSION = vec3(.032,.044,.014)*tip;
}
