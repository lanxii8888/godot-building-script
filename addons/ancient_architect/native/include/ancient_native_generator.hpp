#pragma once
#include <vector>
namespace aa {
// Inputs: width, depth, height, floors, bays, lift, projection, gallery,
// style, base, lanterns, plaque, seed, tile pitch, curvature, post width.
// Additional fields 16-31 configure European geometry. Legacy 16-field calls remain supported.
constexpr int fields = 32;
std::vector<float> generate(const float *parameters);
}