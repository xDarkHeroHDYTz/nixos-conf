#ifndef NIGHT_TEMPERATURE_H
#define NIGHT_TEMPERATURE_H

#include <math.h>

static inline int night_temperature_for_amount(float amount)
{
    int temperature = (int)lroundf(6500.0f - 3000.0f * amount);
    temperature = ((temperature + 25) / 50) * 50;

    if (temperature < 3500)
        temperature = 3500;
    if (temperature > 6500)
        temperature = 6500;

    return temperature;
}

#endif
