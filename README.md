# scattering.nix

Light-scattering codes packaged with [Nix](https://nixos.org), and a small
experiment on how reproducible their results are. Companion to a poster at
ELS XXII (Saariselkä, January 2027).

## Run a code without installing it

```sh
nix run github:arunoruto/scattering.nix#adda -- -shape sphere -size 2 -m 1.6 0.01
nix run github:arunoruto/scattering.nix#mstm-serial -- input.inp
nix run github:arunoruto/scattering.nix#fastmm2 -- -geometry_file geometry.h5
nix develop github:arunoruto/scattering.nix   # shell with all three
```

| package | code | variants |
|---|---|---|
| `adda` | [ADDA](https://github.com/adda-team/adda), discrete dipole approximation | `adda-mpi`, `adda-ocl`, `adda-estimate` |
| `mstm` | [MSTM v4](https://github.com/dmckwski/MSTM), multiple-sphere T-matrix (MPI) | `mstm-serial` |
| `fastmm2` | [FaSTMM2](https://bitbucket.org/planetarysystemresearch/fastmm2), MLFMM-accelerated T-matrix | |

No Nix on a cluster? Bundle a self-contained binary and copy it over:
`nix bundle --bundler github:ralismark/nix-appimage .#adda`.

## Same input, same bits?

`bench/` holds three fixed problems: an ADDA sphere, and a 100-sphere aggregate
(`frac_agg.pos` from the MSTM examples) solved with MSTM and with FaSTMM2. Each
is a Nix derivation that writes every result number as an exact hex float and
the SHA-256 of that digest.

```sh
nix build .#checks.x86_64-linux.bench-mstm && cat result/sha256.txt
nix build .#checks.x86_64-linux.bench-mstm --rebuild   # fails if a rerun differs
bench/repeat.sh adda 20                                # distinct digests in 20 runs
```

CI runs them on four GitHub machines (`.github/workflows/repro.yml`); results
from other machines are in `results/`.

## Abstract and poster

Both are Typst documents built with pinned fonts and packages:

```sh
nix build .#abstract   # ELS XXII abstract (abstract/abstract.typ)
nix build .#poster     # A0 poster (poster/poster.typ, numbers in poster/data.typ)
```
