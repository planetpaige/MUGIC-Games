shader_type spatial;

uniform sampler2D mask_texture : filter_linear_mipmap, repeat_enable;
uniform vec4 color_r : source_color = vec4(0.65, 0.51, 0.29, 1.0);
uniform vec4 color_g : source_color = vec4(0.46, 0.37, 0.36, 1.0);
uniform vec4 color_b : source_color = vec4(0.65, 0.65, 0.65, 1.0);
uniform vec4 color_a : source_color = vec4(0.46, 0.46, 0.46, 1.0);

void fragment() {
	vec3 mask = texture(mask_texture, UV).rgb;
	// Match the package's RGB mask and its remaining, unmasked region.
	float remainder = 1.0 - mask.r - mask.g - mask.b;
	ALBEDO = mask.r * color_r.rgb + mask.g * color_g.rgb
		+ mask.b * color_b.rgb + remainder * color_a.rgb;
	ROUGHNESS = 1.0;
}
