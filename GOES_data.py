# -*- coding: utf-8 -*-
"""
Created on Fri Mar  6 11:15:50 2026

@author: Jake Dunham
GOES-10 near earth data.

GOES-10 specifically had the data in the 2000s.
"""

import xarray as xr
import matplotlib.pyplot as plt
import matplotlib.dates as mdates
import numpy as np

base = 'data/'

solar_flare = xr.open_dataset(f'{base}sci_xrsf-l2-flsum_g15_d20190930_v2-3-0.nc')

times_of_flares = solar_flare.time
fluxes_of_flares = solar_flare.xrsb_flux

print(times_of_flares.values)
print(fluxes_of_flares.values)

#
timeline = xr.open_dataset(f'{base}sci_gxrs-l2-irrad_g15_d20190930_v0-1-0.nc')

times = timeline.time.values.astype('datetime64[s]').astype(int) % (24 * 3600) / 3600
b_flux = timeline.b_flux.values
a_flux = timeline.a_flux.values
b_count = timeline.b_counts.values
a_count = timeline.a_counts.values


for val, meaning in zip(timeline.b_flags.attrs["flag_values"],timeline.b_flags.attrs["flag_meanings"].split()):
    print(f"{val} : {meaning}")

fig, ax = plt.subplots(ncols=3,nrows=1)
ax[0].plot(times,
        timeline["b_flags"].values)

ax[1].plot(times, a_flux, label=r'0.5 $\AA$ - 4.0 $\AA$')
ax[1].plot(times, b_flux, label=r'1.0 $\AA$ - 8.0 $\AA$')
ax[1].set_xlim(times[0],times[-1])
ax[1].legend()
ax[1].set_xlabel('UTC [hh:mm:ss]')
ax[1].set_ylabel(r'X-Ray Flux [Watts $m^{-2}$]')

ax[2].plot(times, a_count)
ax[2].plot(times, b_count)