"""Print every number in result files as an exact hex float, one per line.

Text outputs only carry the digits the code printed; HDF5 datasets carry all
64 bits. Lines are prefixed with file and dataset so diffs point somewhere.
Usage: python digest.py FILE...
"""

import re
import sys

NUM = re.compile(r"[-+]?(?:\d+\.\d*|\.\d+|\d+)(?:[EeDd][-+]?\d+)?")
for path in sys.argv[1:]:
    if path.endswith(".h5"):
        import h5py  # only needed for HDF5 outputs

        with h5py.File(path) as f:
            for name in sorted(f):
                for i, v in enumerate(f[name][()].ravel()):
                    print(f"{path}:{name}:{i} {float(v).hex()}")
    else:
        skip = False
        for no, line in enumerate(open(path), 1):
            # MSTM puts date and solution time on the line after a "time" header.
            if skip or "time" in line.lower():
                skip = "time" in line.lower()
                continue
            for v in NUM.findall(line):
                print(f"{path}:{no} {float(v.replace('D', 'E').replace('d', 'e')).hex()}")
