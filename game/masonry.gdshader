shader_type spatial;
render_mode specular_disabled;
varying vec3 pos;
varying vec3 normal;
uniform bool turf=false;
uniform bool wall=false;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	bool top = normal.y>.6;
	vec2 plane = top ? pos.xz : vec2(pos.x+pos.z,pos.y);
	float aa = clamp(length(fwidth(plane))*.4,.002,.1);
	float grain = noise(plane*22.);
	float wear = noise(plane*4.9);
	float stain = noise(plane*1.27)*.52+wear*.31+grain*.17;
	// Keep the top seams aligned to each metre of removable earth.
	vec2 grid = plane+.5;
	if (!top) {
		grid = plane*vec2(.79,1.48);
		grid.x += floor(grid.y)*.5;
	}
	float seed = hash(floor(grid));
	vec2 local = fract(grid)-.5;
	vec2 f = abs(local);
	float chip = smoothstep(.52,.81,wear*.64+grain*.36);
	float edge = .5-max(f.x,f.y)-.046*chip-.044*smoothstep(.82,1.,f.x+f.y);
	float seam = 1.-smoothstep(.003-aa,.009+aa,edge);
	float chamfer = 1.-smoothstep(.006,.046+aa,edge);
	vec3 base = wall ? vec3(.364,.382,.441) : vec3(.47,.436,.377);
	if(!top && !wall)base = vec3(.31,.202,.156);
	vec3 stone = base*(.71+.225*seed+.335*stain);
	stone += vec3(.084,.057,.021)*(noise(plane*.48)-.44);
	stone += (.065+.053*sign(local.x-local.y))*chamfer;
	stone *= 1.-.53*seam;
	float patchiness = noise(plane*.33);
	float moss = smoothstep(.63,.79,stain+.22*seam+.26*patchiness-.18);
	vec3 green = mix(vec3(.049,.14,.105),vec3(.405,.51,.147),smoothstep(.21,.88,stain));
	if(turf && top)moss = .94;
	if(top && !wall && !turf){
		float r = length(pos.xz);
		float band = min(abs(r-5.65),abs(r-5.86));
		float crest = abs(abs(fract(atan(pos.z,pos.x+.0001)*1.909859+.5)-.5)*.8+abs(r-5.75)-.26);
		float inlay = 1.-smoothstep(.018,.04+aa,min(band,crest));
		stone = mix(stone,vec3(.76,.46,.153),inlay*smoothstep(.24,.51,stain));
	}
	if(wall && !top){
		float foot = smoothstep(-.22,.81,pos.y+.29*(wear-.5));
		stone *= mix(.58,1.,foot);
		moss = max(moss,(1.-foot)*smoothstep(.34,.82,stain));
	}
	ALBEDO = mix(stone,green,moss);
}
