shader_type sky;
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 f=fract(p),i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float clouds(vec2 p){
	return noise(p)*.56+noise(p*2.1)*.27+noise(p*4.3)*.12+noise(p*9.)*.05;
}
// A late sun over the western islands. Match the key light on the court.
void sky(){
	vec3 d = normalize(EYEDIR);
	vec3 sun = normalize(vec3(-.528,.545,-.652));
	float toward = max(dot(sun,d),0.);
	float h = max(d.y,0.);
	vec3 horizon = mix(vec3(.82,.84,.92),vec3(1.,.775,.56),pow(toward,3.));
	vec3 sky_color = mix(horizon,vec3(.205,.49,.79),smoothstep(.0,.41,h));
	sky_color = mix(sky_color,vec3(.059,.209,.50),smoothstep(.32,1.,h));
	if (d.y<0.){
		sky_color = mix(horizon,vec3(.36,.48,.7),smoothstep(0.,.65,-d.y));
	}
	vec2 p = d.xz/(abs(d.y)+.12)*vec2(1.46,2.32);
	float bank = clouds(p);
	float mass = smoothstep(.49,.65,bank);
	float shadow = clouds(p+vec2(-.085,.122));
	float edge = smoothstep(.12,.51,.51-shadow+.5*bank);
	vec3 shade = mix(vec3(.45,.54,.735),vec3(.74,.77,.89),edge);
	float light = smoothstep(.01,.136,bank-shadow+.033);
	vec3 cloud = mix(shade,vec3(1.,.897,.724),light*.9);
	cloud += vec3(.16,.086,.035)*pow(toward,7.);
	float fade = smoothstep(.017,.145,abs(d.y));
	vec3 color = mix(sky_color,cloud,mass*fade*.94);
	color += vec3(.42,.24,.083)*pow(toward,18.);
	color = mix(color,vec3(1.,.97,.826),smoothstep(.9991,.99938,toward));
	COLOR = color;
}
