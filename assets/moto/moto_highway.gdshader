shader_type canvas_item;

// High-speed 1/z perspective constants (MUST match MotoTransitionView.gd exactly!)
uniform float horizon_y = 0.42;
uniform float cam_h = 0.36;
uniform float hit_y = 0.84;
uniform float road_half_at_hit = 0.38;

// Live musical & ride uniforms (driven by 20Hz Chromes and Bones audio telemetry)
uniform float song_beat = 0.0;        // Continuous 140.520 BPM phase-locked beat counter
uniform float beat_pulse = 0.0;       // 1.0 on real drum hit
uniform float bar_pulse = 0.0;        // 1.0 on 4-beat downbeat
uniform float sub_bass = 0.0;         // Real-time sub-bass energy [0..1]
uniform float high_energy = 0.0;      // Real-time high-freq sparkle [0..1]
uniform float hit_flash = 0.0;        // Flashes brightly on validated rhythm hit
uniform float arc_blend = 0.0;        // 0.0 = Arc 1 (Industrial), 1.0 = Arc 2 (Neon Metropolis)
uniform float curve = 0.0;            // Road curvature [-1..1]
uniform float cam_roll = 0.0;         // Dynamic motorcycle banking angle (radians)
uniform float cam_offset_x = 0.0;     // Subtle vanishing-point counter-shift when carving
uniform float bike_x = 0.0;           // Free continuous analog motorcycle X [-1..1]
uniform float boost_amount = 0.0;     // 0..1.25 turbo / overdrive glow
uniform float speed_scale = 1.20;     // Progressive 3D highway speed multiplier (1.18 -> 1.82!)

float road_center_uv(float dy) {
	float t = clamp(dy / (hit_y - horizon_y), 0.0, 1.5);
	float inv = max(0.0, 1.0 - t);
	return 0.5 + cam_offset_x * inv + curve * 0.34 * inv * inv;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	// Dynamic camera banking around horizon center
	vec2 centered = UV - vec2(0.5, horizon_y);
	float cs = cos(cam_roll);
	float sn = sin(cam_roll);
	vec2 uv = vec2(centered.x * cs - centered.y * sn, centered.x * sn + centered.y * cs) + vec2(0.5, horizon_y);

	// Steady 1/z camera perspective (zero micro-recoil / zoom jerk!)
	float z_hit = cam_h / (hit_y - horizon_y);
	float road_w_base = road_half_at_hit * z_hit;

	vec3 arc1_sky_top = vec3(0.40, 0.28, 0.18);
	vec3 arc1_sky_hor = vec3(0.76, 0.63, 0.45);
	vec3 arc2_sky_top = vec3(0.015, 0.04, 0.11);
	vec3 arc2_sky_hor = vec3(0.08, 0.23, 0.37);

	vec3 sky_top = mix(arc1_sky_top, arc2_sky_top, arc_blend);
	vec3 sky_hor = mix(arc1_sky_hor, arc2_sky_hor, arc_blend);
	vec3 accent = mix(vec3(0.98, 0.68, 0.22), vec3(0.22, 0.94, 1.00), arc_blend);
	vec3 hot_accent = mix(vec3(1.0, 0.42, 0.16), vec3(0.95, 0.24, 0.88), arc_blend);

	vec3 col = vec3(0.0);

	if (uv.y < horizon_y) {
		// ---- SKY + VOLUMETRIC BEAMS / CYBER SEARCHLIGHTS ----
		float st = clamp(uv.y / max(0.001, horizon_y), 0.0, 1.0);
		col = mix(sky_top, sky_hor, pow(st, 1.35));

		// Sun / neon core halo behind skyline
		vec2 sun_uv = vec2(0.5 + cam_offset_x * 0.45 - curve * 0.14, horizon_y - 0.02);
		vec2 dsun = (uv - sun_uv) * vec2(1.77, 1.0);
		float sdist = length(dsun);
		float halo = exp(-sdist * (4.5 - sub_bass * 1.5)) * (0.30 + beat_pulse * 0.25 + sub_bass * 0.36 + boost_amount * 0.22);
		col += accent * halo;
		col += hot_accent * exp(-sdist * 9.0) * (sub_bass * 0.28 + hit_flash * 0.24);

		// Sweeping beat-reactive volumetric sky lasers / searchlights!
		vec2 p_l = uv - vec2(0.22, horizon_y + 0.02);
		vec2 p_r = uv - vec2(0.78, horizon_y + 0.02);
		float ang_l = atan(p_l.x, -p_l.y) - sin(song_beat * 0.3927) * 0.48;
		float ang_r = atan(p_r.x, -p_r.y) + sin(song_beat * 0.3927 + 1.2) * 0.48;
		float beam_l = exp(-abs(ang_l) * 14.0) * (1.0 - st * 0.35);
		float beam_r = exp(-abs(ang_r) * 14.0) * (1.0 - st * 0.35);
		float beam_power = (0.09 + arc_blend * 0.20) * (0.5 + beat_pulse * 0.7 + sub_bass * 0.5);
		col += accent * beam_l * beam_power;
		col += mix(accent, hot_accent, 0.55) * beam_r * beam_power;

		float mist = smoothstep(0.60, 1.0, st);
		col = mix(col, sky_hor * (1.0 + beat_pulse * 0.12 + sub_bass * 0.14), mist * 0.48);
	} else {
		// ---- HIGH-SPEED 1/z PERSPECTIVE HIGHWAY ----
		float dy = max(0.0015, uv.y - horizon_y);
		float z = cam_h / dy;
		float beats_ahead = (z - z_hit) / max(0.5, speed_scale);
		float world_beat = song_beat + beats_ahead;
		float fog = clamp(exp(-max(0.0, beats_ahead) * 0.24), 0.0, 1.0);

		float cx = road_center_uv(dy);
		float hw = road_w_base / z;
		float rx = (uv.x - cx) / max(0.0005, hw);
		float abs_rx = abs(rx);

		// ---- RICH TEXTURED LATERAL TERRAIN (3D 1/z perspective!) ----
		float depth_grad = clamp(dy * 2.0, 0.0, 1.0);
		float n_macro = vnoise(vec2(rx * 0.85, world_beat * 0.42));
		float n_mid = vnoise(vec2(rx * 2.4, world_beat * 1.45));
		float n_grit = vnoise(vec2(rx * 7.5, world_beat * 4.5));

		// Act 1: Sun-baked ochre desert earth, wind-swept sand ripples, gravel verge & shoulder ruts!
		vec3 a1_far = vec3(0.50, 0.36, 0.24);
		vec3 a1_near = vec3(0.24, 0.17, 0.11);
		vec3 arc1_gnd = mix(a1_far, a1_near, depth_grad);
		// Warm sunlit dune ridges & terracotta strata
		float dune_wave = sin(rx * 2.2 + world_beat * 0.85 + n_macro * 3.2) * 0.5 + 0.5;
		arc1_gnd = mix(arc1_gnd * 0.84, arc1_gnd * 1.24, dune_wave * 0.52 + n_macro * 0.28);
		// Fine desert grit, dry scrub patches & gravel pebbles near the highway
		arc1_gnd *= mix(0.88, 1.14, n_mid * 0.65 + n_grit * 0.35);
		float verge_mask = smoothstep(1.85, 1.12, abs_rx);
		vec3 gravel_col = mix(vec3(0.20, 0.16, 0.13), vec3(0.32, 0.25, 0.19), n_grit);
		arc1_gnd = mix(arc1_gnd, gravel_col, verge_mask * 0.65);
		// Subtle parallel tire/drainage track right along the outer verge
		float rut = exp(-pow((abs_rx - 1.34) * 14.0, 2.0));
		arc1_gnd *= 1.0 - rut * 0.22;
		// Subtle warm golden light spill near the roadside
		arc1_gnd += vec3(0.95, 0.60, 0.22) * exp(-max(0.0, abs_rx - 1.08) * 3.8) * (0.09 + beat_pulse * 0.06) * fog;

		// Act 2: Rain-slicked dark cyber concrete deck, recessed conduit strips & neon tower reflections!
		vec3 a2_far = vec3(0.045, 0.095, 0.19);
		vec3 a2_near = vec3(0.016, 0.032, 0.075);
		vec3 arc2_gnd = mix(a2_far, a2_near, depth_grad);
		// Concrete service panels + wet micro-grain sheen
		float slab_x = smoothstep(0.045, 0.0, abs(fract(rx * 0.55) - 0.5));
		float slab_z = smoothstep(0.060, 0.0, abs(fract(world_beat * 1.0) - 0.5));
		float slab_seam = max(slab_x, slab_z) * fog;
		arc2_gnd *= mix(0.88, 1.16, n_mid * 0.55 + n_grit * 0.45);
		arc2_gnd = mix(arc2_gnd, arc2_gnd * 0.55, slab_seam * 0.55);
		// Shimmering wet reflections of distant cyan/magenta metropolis towers on the lateral ground!
		float puddle = smoothstep(0.38, 0.78, n_macro * 0.7 + n_mid * 0.3) * fog;
		float refl_band = 0.55 + 0.45 * sin(world_beat * 3.5 + rx * 2.5);
		vec3 neon_refl = mix(accent, hot_accent, smoothstep(1.3, 3.2, abs_rx));
		arc2_gnd += neon_refl * puddle * refl_band * (0.14 + sub_bass * 0.16 + beat_pulse * 0.10);
		// Recessed architectural light conduits running parallel outside the guardrails
		float conduit_1 = exp(-pow((abs_rx - 1.32) * 26.0, 2.0));
		float conduit_2 = exp(-pow((abs_rx - 1.88) * 18.0, 2.0));
		float conduit_dash = smoothstep(0.20, 0.35, fract(world_beat * 1.0)) * smoothstep(0.85, 0.70, fract(world_beat * 1.0));
		arc2_gnd += accent * conduit_1 * (0.32 + beat_pulse * 0.25) * fog;
		arc2_gnd += hot_accent * conduit_2 * conduit_dash * (0.28 + sub_bass * 0.25) * fog;
		// Crisp subtle architectural grid pulse
		float grid_line = max(smoothstep(0.032, 0.0, abs(fract(rx * 0.55) - 0.5)), smoothstep(0.048, 0.0, abs(fract(world_beat * 2.0) - 0.5))) * fog;
		arc2_gnd += mix(accent, hot_accent, sub_bass * 0.35) * grid_line * (0.16 + beat_pulse * 0.18);

		vec3 ground_col = mix(arc1_gnd, arc2_gnd, arc_blend);
		col = ground_col;

		// High-speed glowing shoulders / rumble curbs
		if (abs_rx <= 1.14) {
			float rumble = step(0.5, fract(world_beat * 4.0));
			vec3 sh1 = mix(vec3(0.28, 0.23, 0.19), vec3(0.92, 0.54, 0.18) * (1.0 + beat_pulse * 0.28), rumble);
			vec3 sh2 = mix(vec3(0.05, 0.13, 0.25), vec3(0.22, 0.95, 1.00) * (1.0 + beat_pulse * 0.60 + sub_bass * 0.40), rumble);
			vec3 sh_col = mix(sh1, sh2, arc_blend);
			float outer_ink = smoothstep(1.14, 1.09, abs_rx);
			col = mix(col, sh_col, outer_ink);
		}

		// Asphalt interior (-1.0 .. +1.0)
		if (abs_rx <= 1.01) {
			float seg = step(0.5, fract(world_beat * 2.0));
			vec3 a1_dark = vec3(0.17, 0.16, 0.15);
			vec3 a1_lite = vec3(0.22, 0.20, 0.19);
			vec3 a2_dark = vec3(0.04, 0.068, 0.125);
			vec3 a2_lite = vec3(0.065, 0.11, 0.185);
			vec3 asphalt = mix(mix(a1_dark, a1_lite, seg), mix(a2_dark, a2_lite, seg), arc_blend);

			// Wet mirror skyline reflection shimmer down the highway center!
			float wet_center = exp(-abs_rx * 2.2) * (0.10 + arc_blend * 0.14) * (0.65 + 0.35 * sin(world_beat * 9.0));
			asphalt += mix(accent, hot_accent, 0.35) * wet_center * (0.5 + sub_bass * 0.8);

			// Continuous smooth analog bike headlight / energy track!
			float player_rx = bike_x * 0.82;
			float track_dist = abs(rx - player_rx);
			float bike_beam = exp(-track_dist * 4.2) * smoothstep(-0.3, 2.5, beats_ahead + 0.5);
			asphalt += accent * bike_beam * (0.09 + beat_pulse * 0.08 + boost_amount * 0.12 + hit_flash * 0.16);

			// Arc 2 glowing circuit traces embedded in asphalt
			if (arc_blend > 0.05) {
				float c1 = smoothstep(0.015, 0.0, abs(abs_rx - 0.15));
				float c2 = smoothstep(0.015, 0.0, abs(abs_rx - 0.50));
				float c3 = smoothstep(0.015, 0.0, abs(abs_rx - 0.85));
				float pulse_wave = 0.55 + 0.45 * sin(world_beat * 6.28318);
				asphalt += accent * (c1 + c2 + c3) * arc_blend * (0.22 + beat_pulse * 0.24 + sub_bass * 0.25) * pulse_wave;
			}

			// Crisp glowing edge rails
			float edge_line = smoothstep(0.955, 0.975, abs_rx) * smoothstep(1.01, 0.99, abs_rx);
			vec3 edge_col = mix(vec3(0.94, 0.82, 0.60), vec3(0.48, 0.99, 1.0) * (1.0 + beat_pulse * 0.50), arc_blend);
			asphalt = mix(asphalt, edge_col, edge_line * 0.94);

			// High-speed dashed lane guides (subtle visual reference for analog carving)
			float dash_mask = smoothstep(0.18, 0.24, fract(world_beat * 4.0)) * smoothstep(0.84, 0.78, fract(world_beat * 4.0));
			float div_l = smoothstep(0.018, 0.006, abs(rx + 0.333));
			float div_r = smoothstep(0.018, 0.006, abs(rx - 0.333));
			vec3 div_col = mix(vec3(0.86, 0.78, 0.64), vec3(0.35, 0.95, 1.0), arc_blend);
			asphalt = mix(asphalt, div_col, max(div_l, div_r) * dash_mask * 0.58);

			// ---- HIGH-SPEED 3D RHYTHM BEAT BARS ----
			float beat_dist = abs(fract(world_beat + 0.5) - 0.5);
			float bar_dist = abs(fract((world_beat + 0.5) * 0.25) - 0.5) * 4.0;
			float downbeat_mask = smoothstep(0.09, 0.0, bar_dist);
			float beat_line = smoothstep(0.042, 0.0, beat_dist);

			asphalt += accent * beat_line * (0.26 + beat_pulse * 0.20) * fog;
			asphalt += mix(vec3(1.0, 0.92, 0.60), vec3(0.82, 1.0, 1.0), arc_blend) * downbeat_mask * 0.52 * fog;

			// ---- BLAZING HIT ZONE RECEPTOR STRIP (beats_ahead == 0) ----
			float hit_dist = abs(beats_ahead);
			float hit_band = smoothstep(0.088, 0.0, hit_dist);
			float hit_core = smoothstep(0.022, 0.0, hit_dist);
			asphalt += accent * hit_band * (0.36 + beat_pulse * 0.38 + hit_flash * 0.70);
			asphalt += vec3(1.0, 0.99, 0.95) * hit_core * (0.55 + beat_pulse * 0.45 + hit_flash * 0.75);

			float road_aa = smoothstep(1.01, 0.995, abs_rx);
			col = mix(col, asphalt, road_aa);
		}

		vec3 fog_col = mix(vec3(0.74, 0.61, 0.44), vec3(0.09, 0.23, 0.37), arc_blend);
		col = mix(fog_col, col, smoothstep(0.0, 0.38, fog));
	}

	// AAA Cinematic Vignette + Overdrive Neon Edge Bloom
	vec2 vig_uv = (UV - 0.5) * vec2(1.12, 1.0);
	float vig = smoothstep(0.40, 0.96, length(vig_uv));
	col *= 1.0 - vig * (0.36 - sub_bass * 0.09);
	col += mix(accent, hot_accent, hit_flash * 0.65) * vig * (sub_bass * 0.11 + boost_amount * 0.16 + hit_flash * 0.12) * (0.45 + high_energy * 0.55);

	COLOR = vec4(col, 1.0);
}
