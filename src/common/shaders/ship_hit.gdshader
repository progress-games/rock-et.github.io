shader_type canvas_item;

uniform vec3[10] hits;
uniform float hit_radius = 0.3;
uniform float hit_border = 0.05;
uniform vec4 hit_colour: source_color;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	
	if (c.a != 0.) {
		for (int i = 0; i < 10; i++) {
			float d = distance(UV, hits[i].xy);
			float r = hit_radius * hits[i].z;
			float b = hit_radius * (1. - hits[i].z);
			if (d < r && d > r - b) {
				COLOR = hit_colour;
			}
		}
	}
}