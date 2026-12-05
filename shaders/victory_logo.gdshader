shader_type canvas_item;

uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float time_sec = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 col = tex.rgb;

	// Key out dark background and cool teal/grey studio smoke while preserving warm brass letters & purple tentacles
	float max_ch = max(col.r, max(col.g, col.b));
	float min_ch = min(col.r, min(col.g, col.b));
	float chroma = max_ch - min_ch;
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	float key_val = max(max_ch, lum * 1.15);

	// Studio fog is dark/muted cool teal-grey (blue/green >= ~0.9*red and low/moderate brightness)
	float cool_bias = clamp((max(col.b, col.g) - col.r * 0.94 + 0.025) * 6.5, 0.0, 1.0);
	float muted_dark = (1.0 - smoothstep(0.06, 0.27, max_ch)) * (1.0 - smoothstep(0.05, 0.16, chroma));
	float is_cool_mist = clamp(max(cool_bias * (1.0 - smoothstep(0.10, 0.30, max_ch)), muted_dark), 0.0, 1.0);
	float base_key = smoothstep(0.06, 0.175, key_val);
	float mist_cut = 1.0 - is_cool_mist * 0.96;

	// Remove the clipped upper-left beam cone outside the "LAST" letters
	float upper_left_cut = (1.0 - smoothstep(0.255, 0.33, UV.x)) * (1.0 - smoothstep(0.24, 0.44, UV.y));
	float top_glow_cut = (1.0 - smoothstep(0.18, 0.255, UV.y)) * (1.0 - smoothstep(0.32, 0.45, UV.x));
	float left_cloud_cut = (1.0 - smoothstep(0.18, 0.265, UV.x)) * (1.0 - smoothstep(0.46, 0.62, UV.y)) * (1.0 - smoothstep(0.18, 0.34, max_ch));
	float beam_trim = 1.0 - clamp(max(max(upper_left_cut, top_glow_cut * 0.92), left_cloud_cut), 0.0, 1.0);

	// Tight soft perimeter feather around the lettering + tentacle silhouette
	vec2 q = abs(UV - vec2(0.50, 0.50)) * 2.0;
	float edge_x = smoothstep(0.92, 0.64, q.x);
	float edge_y = smoothstep(0.94, 0.76, q.y);
	float feather = edge_x * edge_y;

	// Subtle warm morning sunlight kiss on the brass lettering
	float breathe = 0.96 + 0.04 * sin(time_sec * 1.8);
	float warmth = smoothstep(0.04, 0.30, col.r - col.b * 0.45);
	col += vec3(0.11, 0.07, 0.02) * warmth * breathe * smoothstep(0.08, 0.45, lum);

	float alpha = clamp(base_key * mist_cut * beam_trim * feather * tex.a * fade_alpha, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
