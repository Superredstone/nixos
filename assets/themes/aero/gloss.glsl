// Glossy glass behind translucent title bars; elsewhere a light blur, since a backdrop effect replaces native blur.
vec4 backdrop(vec2 uv) {
  vec2 texel = 4.0 / umbriel_size;
  vec3 color = vec3(0.0);
  for (int x = -2; x <= 2; x++) {
    for (int y = -2; y <= 2; y++) {
      color += umbriel_sample(clamp(uv + vec2(float(x), float(y)) * texel, 0.0, 1.0)).rgb;
    }
  }
  color /= 25.0;

  // shortcut: title bars are told apart by height (30 in umbriel.toml), change both together
  if (umbriel_size.y <= 34.0) {
    float side = uv.x * 2.0 - 1.0;
    float edge = 0.52 - 0.08 * side * side;
    float cap = 1.0 - smoothstep(edge - 0.03, edge + 0.03, uv.y);
    color = mix(color, vec3(0.45, 0.78, 0.96), 0.55);
    color = mix(color, vec3(1.0), cap * mix(0.75, 0.35, uv.y / edge));
    color = mix(color, vec3(0.80, 0.97, 1.0), smoothstep(0.6, 1.0, uv.y) * 0.45);
  }
  return vec4(color, 1.0);
}
