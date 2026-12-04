#include <assert.h>
#include <stdio.h>

#include "../system/services/steam-session/night-temperature.h"

int main(void)
{
    assert(night_temperature_for_amount(0.0f) == 6500);
    assert(night_temperature_for_amount(1.0f) == 3500);
    assert(night_temperature_for_amount(0.5f) == 5000);
    assert(night_temperature_for_amount(-1.0f) == 6500);
    assert(night_temperature_for_amount(2.0f) == 3500);
    // 0.492 -> 5024 K, que se redondea al múltiplo de 50 más cercano.
    assert(night_temperature_for_amount(0.492f) == 5000);

    puts("night temperature test OK");
    return 0;
}
