shader_type canvas_item;

uniform vec4 shirt_color : source_color = vec4(0.290196, 0.486275, 0.768627, 1.0);

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	// The player atlas uses this exact blue only for the shirt in every frame.
	vec3 atlas_shirt = vec3(74.0, 124.0, 196.0) / 255.0;
	if (all(lessThan(abs(pixel.rgb - atlas_shirt), vec3(0.5 / 255.0)))) {
		COLOR.rgb *= shirt_color.rgb / atlas_shirt;
	}
}
