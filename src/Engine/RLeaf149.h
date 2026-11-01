#ifndef RLEAF149_H
#define RLEAF149_H

/* Hundred-and-forty-ninth batch: the 3x3 double matrix determinant and inverse and the RGB to HSB conversion. */

/* FUN_00254418: determinant of the row-major 3x3 matrix m (cofactor expansion along column 0). */
double RDet3x3(const double m[9]);
/* FUN_002544fc: out = the inverse of m (adjugate over the determinant). */
void RInverse3x3(double out[9], const double m[9]);
/* FUN_001c4248 (KPColor convertRGB:toHSB:): rgb floats to hue, saturation and brightness (all in [0, 1]). */
void RRgbToHsb(const float rgb[3], float hsb[3]);
#endif
