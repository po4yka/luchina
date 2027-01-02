#include "TranslationMath.h"
#include <Accelerate/Accelerate.h>
#include <dispatch/dispatch.h>
#include <math.h>
#include <string.h>

static float halfValue(const uint8_t *p) {
    _Float16 value;
    memcpy(&value, p, 2);
    return value;
}

void translationRow(const uint8_t *p, int kind, int cols, float *out) {
    if (!kind) {
        memcpy(out, p, cols * sizeof(float));
        return;
    }
    for (int b = 0; b < cols; b += 256, out += 256) {
        if (kind == 12) {
            const uint8_t *s = p + 4;
            for (int g = 0; g < 8; ++g) {
                float d = halfValue(p) * (g < 4 ? s[g] & 63 : (s[g+4] & 15) | ((s[g-4] >> 6) << 4));
                float m = halfValue(p + 2) * (g < 4 ? s[g+4] & 63 : (s[g+4] >> 4) | ((s[g] >> 6) << 4));
                const uint8_t *q = p + 16 + (g / 2) * 32;
                for (int i = 0; i < 32; ++i)
                    out[g*32+i] = d * ((q[i] >> (4 * (g % 2))) & 15) - m;
            }
            p += 144;
        } else {
            float d = halfValue(p + 208);
            for (int g = 0; g < 8; ++g) {
                const uint8_t *lo = p + (g / 4) * 64 + (g % 2) * 32;
                const uint8_t *hi = p + 128 + (g / 4) * 32;
                for (int i = 0; i < 32; ++i) {
                    int q = ((lo[i] >> ((g % 4) / 2 * 4)) & 15) | (((hi[i] >> (2 * (g % 4))) & 3) << 4);
                    out[g*32+i] = d * (int8_t)p[192 + g*2 + i/16] * (q - 32);
                }
            }
            p += 210;
        }
    }
}

void translationProject(const uint8_t *weights, int kind, int rows, int cols, const float *input, int count, float *out) {
    if (!kind) {
        cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasTrans, count, rows, cols, 1, input, cols,
                    (const float *)weights, cols, 0, out, rows);
        return;
    }
    int stride = cols / 256 * (kind == 12 ? 144 : 210);
    int tile = count == 1 ? 1 : 128;
    int jobs = rows >= 512 ? 4 : 1;
    int blocks = (rows + tile - 1) / tile;
    float *scratch = malloc(jobs * tile * cols * sizeof(float));
    if (!scratch) {
        out[0] = NAN;
        return;
    }
    dispatch_apply(jobs, DISPATCH_APPLY_AUTO, ^(size_t job) {
        float *buffer = scratch + job * tile * cols;
        int end = (int)(job + 1) * blocks / jobs;
        for (int block = (int)job * blocks / jobs; block < end; ++block) {
            int r = block * tile;
            int n = rows - r < tile ? rows - r : tile;
            for (int i = 0; i < n; ++i)
                translationRow(weights + (r + i) * stride, kind, cols, buffer + i * cols);
            if (count == 1) {
                vDSP_dotpr(buffer, 1, input, 1, out + r, cols);
            } else {
                cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasTrans, count, n, cols, 1, input, cols, buffer, cols, 0, out+r, rows);
            }
        }
    });
    free(scratch);
}

void translationNorm(float *x, int count, int width, const float *weight, const float *bias, float epsilon) {
    for (int r = 0; r < count; ++r, x += width) {
        float center = 0, mean;
        if (bias) vDSP_meanv(x, 1, &center, width);
        for (int j = 0; j < width; ++j) x[j] -= center;
        vDSP_measqv(x, 1, &mean, width);
        float factor = 1 / sqrtf(mean + epsilon);
        for (int j = 0; j < width; ++j) x[j] = x[j] * factor * weight[j] + (bias ? bias[j] : 0);
    }
}

void translationActivate(float *x, const float *gate, int count) {
    for (int i = 0; i < count; ++i) {
        float a = x[i];
        x[i] = gate ? gate[i] * a * 0.5f * (1 + tanhf(0.79788456f * a * (1 + 0.044715f * a * a)))
                    : a * 0.5f * (1 + erff(a * 0.70710678f));
    }
}

void translationRotate(float *x, int count, int heads, int offset, int global) {
    for (int j = 0; j < 128; ++j) {
        float f = powf(global ? 1e6f : 1e4f, -j / 128.0f) / (global ? 8 : 1);
        for (int i = 0; i < count; ++i) {
            float c = cosf((offset + i) * f), s = sinf((offset + i) * f);
            for (int h = 0; h < heads; ++h) {
                float *p = x + (i * heads + h) * 256 + j;
                float a = p[0], b = p[128];
                p[0] = c * a - s * b;
                p[128] = c * b + s * a;
            }
        }
    }
}

void translationAttend(const float *q, const float *k, const float *v, float *output,
                       int count, int length, int heads, int groups, int width, float scale,
                       const float *bias, int causal, int offset) {
    float scores[1024];
    for (int i = 0; i < count; ++i) {
        int n = causal ? offset + i + 1 : length;
        for (int h = 0; h < heads; ++h) {
            int start = (h / (heads / groups)) * width;
            cblas_sgemv(CblasRowMajor, CblasNoTrans, n, width, scale, k+start, groups*width, q, 1, 0, scores, 1);
            if (bias) {
                int half = causal ? 16 : 8;
                for (int j = 0; j < n; ++j) {
                    int delta = j - offset - i, d = abs(delta);
                    int bucket = d < half ? d : half + (int)(logf((float)d / half) / logf(128.0f / half) * half);
                    if (bucket >= 2 * half) bucket = 2 * half - 1;
                    scores[j] += bias[(bucket + (delta > 0 ? 16 : 0)) * heads + h];
                }
            }
            float peak, sum;
            vDSP_maxv(scores, 1, &peak, n);
            for (int j = 0; j < n; ++j) scores[j] -= peak;
            vvexpf(scores, scores, &n);
            vDSP_sve(scores, 1, &sum, n);
            cblas_sgemv(CblasRowMajor, CblasTrans, n, width, 1 / sum, v+start, groups*width, scores, 1, 0, output, 1);
            q += width;
            output += width;
        }
    }
}
