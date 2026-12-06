"""Write the MSTM input and the FaSTMM2 geometry for the same aggregate.

Usage: python geometry.py frac_agg.pos
Monomers have unit radius (size parameter 1 at k = 1) and m = 1.6 + 0.01i.
"""

import sys

import h5py
import numpy as np

xyz = np.loadtxt(sys.argv[1])
n = len(xyz)
m = complex(1.6, 0.01)

with open("mstm.inp", "w") as f:
    f.write("output_file\nmstm.dat\n")
    f.write(f"number_spheres\n{n}\nsphere_data\n")
    for x, y, z in xyz:
        f.write(f"{x},{y},{z},1.0,({m.real},{m.imag})\n")
    f.write("end_of_sphere_data\nend_of_options\n")

# Layout as in FaSTMM2's example.py (Fortran reads (n, 3) as (3, n)).
eps = m**2
with h5py.File("geometry.h5", "w") as f:
    f["coord"] = xyz
    f["radius"] = np.ones(n)
    f["param_r"] = np.full(n, eps.real)
    f["param_i"] = np.full(n, eps.imag)
    f["tind"] = np.ones(n, dtype=np.uint32)
    f["angles"] = np.zeros((n, 3))
