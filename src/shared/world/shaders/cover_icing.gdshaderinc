#ifndef COVER_ICING_INCLUDED
#define COVER_ICING_INCLUDED
float cover_icing(float ice) {
	return smoothstep(0.0, 1.0, ice) * 0.85;
}
#endif
