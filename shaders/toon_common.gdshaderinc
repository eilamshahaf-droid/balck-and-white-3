// Soft cel shading for Black & White 3: the toy dollhouse look.
// Shared by toon.gdshader (solid) and toon_ghost.gdshader (see-through buildings).
// Every number is driven from data/art_style.tres by scripts/art_style.gd.

uniform vec4 albedo : source_color = vec4(1.0);
// The model's own texture (Kenney kit colour maps); plain white when there is none.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float alpha = 1.0;

// Toy-box colours: pigments a little more vivid than life.
uniform float saturation = 1.3;

// Three soft light levels. The dark side keeps band_low of the colour.
uniform float band_low = 0.36;
uniform float band_mid = 0.56;
uniform float band_high = 0.68;
uniform float step1 = 0.45;
uniform float step2 = 0.65;
uniform float softness = 0.06;
uniform vec3 shadow_tint : source_color = vec3(0.66, 0.6, 0.82);
// How much of the sky/ambient light reaches the surface.
uniform float ambient_amount = 0.45;

// The god's sun: crisp cast shadows that fall to their own level, a warm key
// light, and a bright toy-like rim on edges that face the sun.
uniform float shadow_level = 0.3;
uniform float shadow_softness = 0.08;
uniform vec3 key_tint : source_color = vec3(1.0, 0.96, 0.88);
uniform float rim_strength = 0.25;

#ifdef GHOST
// Ordered 4 x 4 dither: the share of pixels kept follows alpha.
const float DITHER[16] = float[](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41,
	0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34);
#endif

float bands(float t) {
	return band_low
		+ (band_mid - band_low) * smoothstep(step1 - softness, step1 + softness, t)
		+ (band_high - band_mid) * smoothstep(step2 - softness, step2 + softness, t);
}

void fragment() {
	vec3 col = albedo.rgb * texture(albedo_tex, UV).rgb;
#ifdef VERTEX_TINT
	// The colour of this vertex, or of this body of the crowd. Godot turns the uniforms above
	// into linear light where the renderer needs it, but leaves these to us.
	col *= OUTPUT_IS_SRGB ? COLOR.rgb : mix(COLOR.rgb / 12.92,
			pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
#endif
	float grey = dot(col, vec3(0.3, 0.59, 0.11));
	col = clamp(mix(vec3(grey), col, saturation), 0.0, 1.0);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	AO = ambient_amount;
	AO_LIGHT_AFFECT = 0.0;
#ifdef GHOST
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if (alpha <= DITHER[cell.y * 4 + cell.x]) {
		discard;
	}
#endif
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		// Half-lambert into three soft bands. Cast shadows get a crisp edge and
		// drop to shadow_level, never black; darker light leans cool, lit faces
		// lean warm, like a sunny toy town.
		float lv = bands(ndl * 0.5 + 0.5);
		float sh = smoothstep(0.5 - shadow_softness, 0.5 + shadow_softness, clamp(ATTENUATION, 0.0, 1.0));
		lv = mix(min(shadow_level, lv), lv, sh);
		float k = clamp((lv - shadow_level) / max(band_high - shadow_level, 0.001), 0.0, 1.0);
		vec3 tint = mix(shadow_tint, key_tint, k);
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * smoothstep(0.0, 0.4, ndl) * sh;
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * (lv * tint + rim * rim_strength);
	} else {
		// Lamps and fire: soft-edged pools of light.
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(0.0, 0.35, ndl) * ATTENUATION;
	}
}
