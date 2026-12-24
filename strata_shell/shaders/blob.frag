#version 440
// A card which melts into the frame around the desk: both are distance fields, joined with round fillets.
// After changing it: /usr/lib/qt6/bin/qsb --qt6 -o blob.frag.qsb blob.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float smoothing;
    float ring;
    float deskRadius;
    vec2 size;
    vec2 origin;
    vec4 box;       // left, top, right, bottom
    vec4 desk;
    vec4 fill;
    vec4 line;
};

float roundedBox(vec2 p, vec4 b, float r) {
    vec2 halfSize = max((b.zw - b.xy) / 2., vec2(0.));
    r = min(r, min(halfSize.x, halfSize.y));
    vec2 q = abs(p - (b.xy + b.zw) / 2.) - halfSize + r;
    return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r;
}

void main() {
    vec2 p = origin + qt_TexCoord0 * size;
    float card = roundedBox(p, box, radius);
    float wall = -roundedBox(p, desk, deskRadius);

    float d = min(card, wall);
    if (smoothing > 0.)
        d = max(smoothing, d) - length(max(smoothing - vec2(card, wall), 0.));

    // The bars draw the frame, this only what the card adds to it
    if (wall - d < .001)
        discard;
    float px = max(fwidth(p.x), .0001);
    float cover = clamp(.5 - d / px, 0., 1.) * clamp(.5 + (wall + ring) / px, 0., 1.);
    float inside = ring > 0. ? clamp(.5 - (d + ring) / px, 0., 1.) : 1.;
    fragColor = mix(line, fill, inside) * cover * qt_Opacity;
}
