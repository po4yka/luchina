#pragma once
#include <stdint.h>

void translationProject(const uint8_t *weights, int kind, int rows, int cols, const float *input, int count, float *output);
void translationRow(const uint8_t *weights, int kind, int cols, float *output);
void translationAttend(const float *q, const float *k, const float *v, float *output,
                       int count, int length, int heads, int groups, int width, float scale,
                       const float *bias, int causal, int offset);
void translationNorm(float *x, int count, int width, const float *weight, const float *bias, float epsilon);
void translationActivate(float *x, const float *gate, int count);
void translationRotate(float *x, int count, int heads, int offset, int global);
