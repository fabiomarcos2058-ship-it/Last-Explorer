shader_type sky;
// Céu procedural: gradiente, sol físico (LIGHT0), nuvens estáticas, estrelas e lua.
// Sem TIME => a radiância é recalculada apenas quando parâmetros mudam (barato em GPUs fracas).

uniform vec3 top_color : source_color = vec3(0.25, 0.42, 0.7);
uniform vec3 horizon_color : source_color = vec3(0.7, 0.75, 0.8);
uniform vec3 ground_color : source_color = vec3(0.2, 0.19, 0.17);
uniform vec3 cloud_color : source_color = vec3(0.9);
uniform vec3 glow_color : source_color = vec3(0.0);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.5;
uniform float sun_size = 0.025;
uniform float sun_disc_energy = 12.0;
uniform float stars = 0.0;
uniform float moon_energy = 0.0;
uniform vec3 moon_dir = vec3(0.3, 0.55, -0.8);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i + vec3(0, 0, 0)), hash(i + vec3(1, 0, 0)), f.x),
				   mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			   mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
				   mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 col = mix(horizon_color, top_color, pow(clamp(h, 0.0, 1.0), 0.45));
	// brilho de poluição luminosa / crepúsculo no horizonte
	col += glow_color * pow(1.0 - clamp(abs(h), 0.0, 1.0), 6.0);
	col = mix(col, ground_color, smoothstep(0.0, -0.1, h));

	float cloud = 0.0;
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.1) * 0.55;
		float c = fbm(vec3(uv * 1.4, 2.7));
		cloud = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.32, c) * smoothstep(0.0, 0.12, h);
	}

	if (LIGHT0_ENABLED) {
		float sd = dot(d, LIGHT0_DIRECTION);
		float disc = smoothstep(cos(sun_size), cos(sun_size * 0.7), sd);
		vec3 sun = LIGHT0_COLOR * LIGHT0_ENERGY;
		col += sun * (pow(max(sd, 0.0), 48.0) * 0.35 + pow(max(sd, 0.0), 5.0) * 0.06);
		col += sun * disc * sun_disc_energy * (1.0 - cloud * 0.9) * step(-0.02, h);
	}

	vec3 cc = cloud_color;
	if (LIGHT0_ENABLED) {
		float sd2 = max(dot(d, LIGHT0_DIRECTION), 0.0);
		cc += LIGHT0_COLOR * pow(sd2, 8.0) * 0.25;
	}
	col = mix(col, cc, cloud * 0.92);

	if (stars > 0.0 && h > 0.0) {
		vec3 sp = floor(d * 380.0);
		float s = hash(sp);
		float tw = hash(sp + 7.0);
		col += vec3(step(0.9972, s) * (0.4 + tw) * stars * (1.0 - cloud) * smoothstep(0.02, 0.3, h));
	}

	float md = dot(d, normalize(moon_dir));
	col += vec3(0.8, 0.85, 1.0) * moon_energy * (smoothstep(0.99955, 0.9997, md) * 4.0 * (1.0 - cloud * 0.8) + pow(max(md, 0.0), 300.0) * 0.4);

	COLOR = col;
}
