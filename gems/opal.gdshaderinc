// Finite domains of ordered silica spheres occupy four strata within the stock.
// They redirect selected wavelengths between the transmitted and diffracted
// paths. The only source radiance is the shared studio beyond the cut.
#include "res://gems/opal_medium.gdshaderinc"

vec3 opal_lapped(float light) {
	if (light < -0.33) { return vec3(0.545,0.616,0.718); }
	if (light < 0.24) { return vec3(0.714,0.796,0.859); }
	return vec3(0.843,0.902,0.918);
}

// Evaluate the ray redirected by one colour domain. Absorption and haze occur
// on both sides of the domain. A grazing ray may reach a second boundary by TIR.
// Secondary branches omit higher-order diffraction between different domains.
float opal_redirected_light(vec3 p,vec3 direction,int band,float index,float blur,mat4 to_world) {
	float light = 0.0;
	float weight = 1.0;
	for (int i=0;i<3;i++) {
		if (weight<0.025) { break; }
		float gap;
		vec4 hit = back_face(p+0.00016*direction,direction,gap);
		float distance = hit.w+0.00016;
		if (hit.w<=0.000001 || distance>6.0) { break; }
		vec3 q=(p+0.5*distance*direction)/rough_radii;
		float extinction=absorption_rgb[band]+opal_scattering_coefficient(q)+opal_host_absorption(q);
		weight *= exp(-extinction*distance);
		p += distance*direction;
		float c1 = max(0.0,dot(direction,hit.xyz));
		float sin2 = index*index*(1.0-c1*c1);
		if (sin2 < 1.0) {
			float f = dielectric_fresnel(index,1.0,c1,sqrt(1.0-sin2));
			vec3 outgoing = refract(direction,-hit.xyz,index);
			light += weight*(1.0-f)*transmitted_studio(p,outgoing,blur,band,to_world);
			weight *= f;
		}
		direction = reflect(direction,hit.xyz);
	}
	return light;
}

// Single scattering integrated over each clear interval between domains.
// The key subtends approximately 0.40 sr at the exhibit's centre.
void opal_clear_interval(vec3 origin,vec3 direction,float distance,int band,float incident_mean,
		inout float radiance,inout float energy) {
	vec3 q=(origin+0.5*distance*direction)/rough_radii;
	float scatter=opal_scattering_coefficient(q);
	float extinction=absorption_rgb[band]+opal_host_absorption(q)+scatter;
	float transmit = exp(-extinction*distance);
	radiance += energy*(1.0-transmit)*(scatter/extinction)*incident_mean;
	energy *= transmit;
}

vec4 opal_incident_cone(vec3 sample_point,vec3 studio_direction,float solid_fraction,int band,float index,mat4 to_world) {
	vec3 to_key = transpose(world_rotation)*normalize(studio_direction);
	float gap;
	vec4 wall = back_face(sample_point,to_key,gap);
	// One fixed-point step connects the internal point to the centre of the
	// broad key through a Snell interface, including the illuminated cut.
	vec3 source_ray = -refract(-to_key,wall.xyz,1.0/index);
	wall = back_face(sample_point,source_ray,gap);
	float c1 = clamp(dot(source_ray,wall.xyz),0.0,1.0);
	float sin2 = index*index*(1.0-c1*c1);
	if (sin2>=1.0) { return vec4(source_ray,0.0); }
	vec3 out_dir = refract(source_ray,-wall.xyz,index);
	float f = dielectric_fresnel(index,1.0,c1,sqrt(1.0-sin2));
	vec3 q=(sample_point+0.5*wall.w*source_ray)/rough_radii;
	float extinction=absorption_rgb[band]+opal_scattering_coefficient(q)+opal_host_absorption(q);
	float transmit=exp(-extinction*wall.w);
	float external = transmitted_studio(sample_point+wall.w*source_ray,out_dir,0.095,band,to_world);
	return vec4(source_ray,(1.0-f)*transmit*external*solid_fraction);
}

// Cosine-power lobe integrated over each source solid angle. Its
// integral is unity over the hemisphere, in addition to a sharp core.
float opal_mosaic_lobe(vec3 centre,vec4 incident) {
	return incident.w*10.0*pow(max(0.0,dot(centre,incident.xyz)),4.0);
}

const int OPAL_HITS = 6;

void opal_segment(vec3 p,vec3 direction,float distance,int band,float index,float blur,
		mat4 to_world,inout float radiance,inout float energy) {
	vec3 bedding = normalize(vec3(-0.17,0.80,0.58));
	vec3 u = normalize(cross(bedding,vec3(0.0,0.0,1.0)));
	vec3 v = cross(bedding,u);
	float depths[6];
	vec4 lobes[6];
	int count=0;
	float central_wavelength = band==0 ? 625.0 : (band==1 ? 536.0 : 455.0);
	for (int bed=0;bed<4;bed++) {
		for (int j=0;j<4;j++) {
			for (int i=0;i<4;i++) {
				vec3 id=vec3(float(i),float(bed),float(j));
				vec3 seed=vec3(hash3(id+1.7),hash3(id+16.8),hash3(id+33.3));
				vec2 grid=(vec2(float(i),float(j))-1.5)*0.55+(seed.xy-0.5)*0.36;
				float height=-0.59+0.36*float(bed)+0.14*(seed.z-0.5);
				vec3 centre=rough_radii*(bedding*height+u*grid.x+v*grid.y);
				vec3 offset=centre-p;
				float projected=dot(offset,direction);
				vec3 perpendicular=offset-projected*direction;
				if (dot(perpendicular,perpendicular)>0.41 || projected < -0.65 || projected>distance+0.65) { continue; }
				vec3 shape=vec3(hash3(id+49.1),hash3(id+62.4),hash3(id+78.2));
				vec3 family=bedding;
				if (bed==0 || bed==2) { family=normalize(vec3(-0.67,0.64,0.29)); }
				if (bed==1) { family=normalize(vec3(0.36,0.79,0.53)); }
				vec3 face=normalize(family+u*(shape.x-0.5)*1.24+v*(shape.y-0.5)*1.17);
				float denom=dot(direction,face);
				if (abs(denom)<0.06) { continue; }
				float t=dot(offset,face)/denom;
				if (t<0.002 || t>distance-0.002) { continue; }
				vec3 hit=p+t*direction;
				float interior=1.0-length(hit/rough_radii);
				if (interior<0.087) { continue; }
				vec3 major=normalize(cross(face,vec3(0.0,0.0,1.0)));
				vec3 minor=cross(face,major);
				float angle=6.283185*shape.z;
				vec2 uv=vec2(dot(hit-centre,major),dot(hit-centre,minor));
				uv=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*uv;
				uv/=vec2(0.285+0.255*seed.x,0.122+0.205*seed.y);
				float bounds=max(abs(uv.y+0.16*uv.x),max(abs(0.90*uv.x+0.36*uv.y),abs(0.79*uv.x-0.58*uv.y)));
				float coverage=(1.0-smoothstep(0.84,1.035,bounds))*smoothstep(0.087,0.18,interior);
				if (coverage<0.015) { continue; }
				// Bragg reflection in the silica lattice. The finite spread
				// combines spacing disorder with the bandwidth of each sensor.
				float deposition=0.5+0.5*sin(5.5*centre.x-3.3*centre.z+1.2*sin(2.6*centre.y+1.1*centre.x));
				float spacing=mix(164.0,296.0,mix(hash3(id+97.3),deposition,0.50));
				if (bed==0 || bed==2) { spacing+=34.0; }
				spacing+=5.3*sin(2.8*uv.x+1.5*uv.y+4.2*seed.x);
				vec3 local_face=normalize(face+0.10*uv.x*major+0.065*uv.y*minor);
				float peak=2.0*1.45*spacing*abs(dot(direction,local_face));
				float sigma_nm=27.0+10.0*seed.z;
				float wavelength_delta=max(0.0,abs(central_wavelength-peak)-14.0)/sigma_nm;
				float coefficient=coverage*(0.79+0.18*shape.z)*exp(-0.5*wavelength_delta*wavelength_delta);
				if (coefficient<0.007) { continue; }
				int slot=count;
				if (count==OPAL_HITS) {
					if (t>=depths[OPAL_HITS-1]) { continue; }
					slot=OPAL_HITS-1;
				} else { count++; }
				for (int k=0;k<OPAL_HITS-1;k++) {
					if (slot<=0) { break; }
					if (t>=depths[slot-1]) { break; }
					depths[slot]=depths[slot-1]; lobes[slot]=lobes[slot-1]; slot--;
				}
				depths[slot]=t;
				lobes[slot]=vec4(local_face,coefficient);
			}
		}
	}
	vec3 middle=p+0.5*distance*direction;
	vec4 key=opal_incident_cone(middle,studio_key_dir,0.033,band,index,to_world);
	vec4 fill=opal_incident_cone(middle,STUDIO_FILL_DIR,0.043,band,index,to_world);
	vec4 rim=opal_incident_cone(middle,STUDIO_RIM_DIR,0.020,band,index,to_world);
	vec4 table=opal_incident_cone(middle,vec3(0.12,-0.98,0.09),0.23,band,index,to_world);
	float mean_incident=key.w+fill.w+rim.w+table.w;
	float previous=0.0;
	for (int h=0;h<count;h++) {
		float depth=depths[h];
		opal_clear_interval(p+previous*direction,direction,depth-previous,band,mean_incident,radiance,energy);
		vec3 diffracted=reflect(direction,lobes[h].xyz);
		float diverted=energy*lobes[h].w;
		float core=opal_redirected_light(p+depth*direction,diffracted,band,index,max(0.065,blur),to_world);
		float mosaic=opal_mosaic_lobe(diffracted,key)+opal_mosaic_lobe(diffracted,fill)
				+opal_mosaic_lobe(diffracted,rim)+opal_mosaic_lobe(diffracted,table);
		vec3 facing=dot(direction,lobes[h].xyz)<0.0 ? lobes[h].xyz : -lobes[h].xyz;
		float diffuse=4.0*(key.w*max(0.0,dot(facing,key.xyz))+fill.w*max(0.0,dot(facing,fill.xyz))
				+rim.w*max(0.0,dot(facing,rim.xyz))+table.w*max(0.0,dot(facing,table.xyz)));
		radiance+=diverted*(0.22*core+0.36*mosaic+0.42*diffuse);
		energy-=diverted;
		previous=depth;
	}
	opal_clear_interval(p+previous*direction,direction,distance-previous,band,mean_incident,radiance,energy);
}
