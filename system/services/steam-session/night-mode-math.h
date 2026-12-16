#ifndef NIGHT_MODE_MATH_H
#define NIGHT_MODE_MATH_H

static inline float night_mode_temperature(float amount)
{
    return 6500.0f - 3000.0f * amount;
}

#endif
