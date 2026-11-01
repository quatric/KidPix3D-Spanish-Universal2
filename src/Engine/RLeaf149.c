#include "RLeaf149.h"
#include <math.h>

double RDet3x3(const double m[9])
{
    double det = 0.0;
    for (int j = 0; j < 3; j++) {
        double l[4];
        int n = 0;
        for (int r = 0; r < 3; r++) {
            if (r == j) continue;
            l[n * 2] = m[r * 3 + 1];
            l[n * 2 + 1] = m[r * 3 + 2];
            n++;
        }
        double sign = (j % 2 == 0) ? 1.0 : -1.0;
        det = (l[0] * l[3] - l[1] * l[2]) * m[j * 3] * sign + det;
    }
    return det;
}

void RInverse3x3(double out[9], const double m[9])
{
    double det = RDet3x3(m);
    for (int r = 1; r <= 3; r++) {
        for (int c = 1; c <= 3; c++) {
            double sign = ((c + r) % 2 == 0) ? 1.0 : -1.0;
            double l[4];
            int n = 0;
            for (int i = 1; i <= 3; i++) {
                if (i == c) continue;
                int k = 0;
                for (int j = 1; j <= 3; j++) {
                    if (j == r) continue;
                    l[n * 2 + k] = m[(i - 1) * 3 + (j - 1)];
                    k++;
                }
                n++;
            }
            out[(r - 1) * 3 + (c - 1)] = (sign * (l[0] * l[3] - l[1] * l[2])) / det;
        }
    }
}

void RRgbToHsb(const float rgb[3], float hsb[3])
{
    float r = rgb[0], g = rgb[1], b = rgb[2];
    float mx = fmaxf(fmaxf(r, g), b);
    float h = 0.0f, s = 0.0f;
    if (mx != 0.0f) {
        float d = mx - fminf(fminf(r, g), b);
        s = d / mx;
        if (s != 0.0f) {
            float t;
            if (r == mx) {
                t = (g - b) / d;
                if (t < 0.0f) t += 6.0f;
            } else if (g == mx) {
                t = (b - r) / d + 2.0f;
                if (t < 0.0f) t += 6.0f;
            } else if (b == mx) {
                t = (r - g) / d + 4.0f;
                if (t < 0.0f) t += 6.0f;
            } else {
                t = 0.0f;
            }
            h = t / 6.0f;
        }
    }
    hsb[0] = h;
    hsb[1] = s;
    hsb[2] = mx;
}
