shader_type canvas_item;

uniform vec2[10] bites;
uniform float bite_size;
uniform float modulate = 0.;


void fragment() {
	for (int i = 0; i < 10; i++) {
		if (bites[i].x == 0. && bites[i].y == 0.) {
			continue;
		}
		if (distance(bites[i], UV) <= bite_size) {
			COLOR.a *= modulate;
		}
	}
}
