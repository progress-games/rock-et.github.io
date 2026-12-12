shader_type canvas_item;

uniform vec3[100] cracks;
uniform vec4 water_colour : source_color;
uniform vec2 pull_towards;

void fragment() {
	for (int i = 0; i < 100; i ++) {
		vec2 pulled_coords = UV;
		pulled_coords.x += UV.x * distance(UV.x, pull_towards.x) * -.05;
		pulled_coords.y += UV.y * distance(UV.y, pull_towards.y) * -.05;
		
		float breaks = 10. * (cracks[i].z / .02);
		float a = atan(UV.y - cracks[i].y, UV.x - cracks[i].x);
		float b = asin(sin(a * breaks));
		
		float d = cracks[i].z + b * cracks[i].z / ((breaks / 10.) * 4.);
		
		if (distance(pulled_coords, cracks[i].xy) <= d && COLOR.a > 0.) {
			COLOR = water_colour;
		}
	}
}
