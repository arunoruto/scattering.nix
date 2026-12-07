<a id="readme-top"></a>

[![Contributors][contributors-shield]][contributors-url]
[![Forks][forks-shield]][forks-url]
[![Stargazers][stars-shield]][stars-url]
[![Issues][issues-shield]][issues-url]

<br />
<div align="center">

<h3 align="center">scattering.nix</h3>

  <p align="center">
    Light-scattering codes packaged with Nix, and a small experiment on how reproducible their results are.
    <br />
    Companion to a poster at ELS XXII (Saariselkä, January 2027).
    <br />
    <br />
    <a href="https://github.com/arunoruto/scattering.nix/issues/new?labels=bug">Report Bug</a>
    &middot;
    <a href="https://github.com/arunoruto/scattering.nix/issues/new?labels=enhancement">Request Feature</a>
  </p>
</div>

<details>
  <summary>Table of Contents</summary>
  <ol>
    <li>
      <a href="#about-the-project">About The Project</a>
      <ul>
        <li><a href="#built-with">Built With</a></li>
      </ul>
    </li>
    <li>
      <a href="#getting-started">Getting Started</a>
      <ul>
        <li><a href="#prerequisites">Prerequisites</a></li>
        <li><a href="#installation">Installation</a></li>
      </ul>
    </li>
    <li>
      <a href="#usage">Usage</a>
      <ul>
        <li><a href="#run-a-code-without-installing-it">Run a code without installing it</a></li>
        <li><a href="#develop-a-code-in-its-build-environment">Develop a code in its build environment</a></li>
        <li><a href="#on-a-cluster">On a cluster</a></li>
        <li><a href="#same-input-same-bits">Same input, same bits?</a></li>
        <li><a href="#abstract-and-poster">Abstract and poster</a></li>
      </ul>
    </li>
    <li><a href="#contributing">Contributing</a></li>
    <li><a href="#contact">Contact</a></li>
    <li><a href="#acknowledgments">Acknowledgments</a></li>
  </ol>
</details>

## About The Project

Scattering codes are Fortran or C programs that need a compiler, FFTW or BLAS, often MPI or OpenCL, and a Makefile.
This flake packages three of them for Linux (x86_64, aarch64) and macOS (Apple silicon):

| package | code | variants |
|---|---|---|
| `adda` | [ADDA](https://github.com/adda-team/adda), discrete dipole approximation | `adda-mpi`, `adda-ocl`, `adda-estimate` |
| `mstm` | [MSTM v4](https://github.com/dmckwski/MSTM), multiple-sphere T-matrix (MPI) | `mstm-serial` |
| `fastmm2` | [FaSTMM2](https://bitbucket.org/planetarysystemresearch/fastmm2), MLFMM-accelerated T-matrix | `fastmm2-nofma`, `fastmm2-extblas` |

Every input of every package, down to the compiler and the C library, is pinned by `flake.lock`.
The same recipe gives the same binary on every machine, for running a code and for developing it.
`bench/` turns three fixed problems into Nix builds and checks whether the results are the same bits across machines and runs.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

### Built With

* [![Nix][Nix-badge]][Nix-url]
* [![Fortran][Fortran-badge]][Fortran-url]
* [![C][C-badge]][C-url]
* [![Python][Python-badge]][Python-url]
* [![Typst][Typst-badge]][Typst-url]
* [![GitHub Actions][Actions-badge]][Actions-url]

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Getting Started

### Prerequisites

* [Nix](https://nixos.org/download/) with flakes enabled. Without them enabled in `nix.conf`, add
  `--extra-experimental-features 'nix-command flakes'` to every command below.

### Installation

Nothing needs to be installed to run a code; see [Usage](#usage). To keep one:

```sh
nix profile install github:arunoruto/scattering.nix#adda
```

Or use the flake as an input of your own flake:

```nix
inputs.scattering.url = "github:arunoruto/scattering.nix";
# packages: inputs.scattering.packages.${system}.adda
```

To work on the repository itself:

```sh
git clone https://github.com/arunoruto/scattering.nix.git
cd scattering.nix
nix flake check
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Usage

### Run a code without installing it

```sh
nix run github:arunoruto/scattering.nix#adda -- -shape sphere -size 2 -m 1.6 0.01
nix run github:arunoruto/scattering.nix#mstm-serial -- input.inp
nix run github:arunoruto/scattering.nix#fastmm2 -- -geometry_file geometry.h5
nix develop github:arunoruto/scattering.nix   # shell with all three
```

Variants differ by one argument, e.g. `adda.override { target = "mpi"; }` or
`adda.override { fftwPlanner = "FFTW_ESTIMATE"; }`.

### Develop a code in its build environment

`nix develop` on a package opens a shell with the compiler, libraries and tools that package is built with,
the same on every machine. Build a checkout of the code there:

```sh
nix develop github:arunoruto/scattering.nix#adda
git clone https://github.com/adda-team/adda && cd adda/src
make seq            # on macOS: make seq CC=$CC, until adda-team/adda#355 is merged
```

`nix develop github:arunoruto/scattering.nix#fastmm2` gives CMake, gfortran and HDF5 for FaSTMM2 in the same way.
With [direnv](https://direnv.net), a line `use flake github:arunoruto/scattering.nix#adda` in `.envrc` loads the shell on `cd`.

### On a cluster

No Nix on a cluster? Bundle a self-contained binary and copy it over:

```sh
nix bundle --bundler github:ralismark/nix-appimage .#adda
```

### Same input, same bits?

`bench/` holds three fixed problems: an ADDA sphere, and a 100-sphere aggregate (`frac_agg.pos` from the MSTM examples)
solved with MSTM and with FaSTMM2. Each is a Nix derivation that writes every result number as an exact hex float and
the SHA-256 of that digest.

```sh
nix build .#checks.x86_64-linux.bench-mstm && cat result/sha256.txt
nix build .#checks.x86_64-linux.bench-mstm --rebuild   # fails if a rerun differs
bench/repeat.sh adda 20                                # distinct digests in 20 runs
```

CI runs them on five GitHub runners, x86_64 and aarch64 Linux and an Apple M1 (`.github/workflows/repro.yml`);
results from those and from other machines are in `results/`.

### Abstract and poster

Both are Typst documents built with pinned fonts and packages:

```sh
nix build .#abstract   # ELS XXII abstract (abstract/abstract.typ)
nix build .#poster     # A0 poster (poster/poster.typ, numbers in poster/data.typ)
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Contributing

A new code is a recipe in `pkgs/` and one line in `flake.nix`; its benchmark goes in `bench/default.nix`.

1. Fork the Project
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`)
3. Commit your Changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the Branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Contact

Project Link: [https://github.com/arunoruto/scattering.nix](https://github.com/arunoruto/scattering.nix)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Acknowledgments

* [ADDA](https://github.com/adda-team/adda) by M. A. Yurkin, A. G. Hoekstra and contributors
* [MSTM](https://github.com/dmckwski/MSTM) by D. W. Mackowski
* [FaSTMM2](https://bitbucket.org/planetarysystemresearch/fastmm2) by J. Markkanen and contributors
* [Best-README-Template](https://github.com/othneildrew/Best-README-Template)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

[contributors-shield]: https://img.shields.io/github/contributors/arunoruto/scattering.nix.svg?style=for-the-badge
[contributors-url]: https://github.com/arunoruto/scattering.nix/graphs/contributors
[forks-shield]: https://img.shields.io/github/forks/arunoruto/scattering.nix.svg?style=for-the-badge
[forks-url]: https://github.com/arunoruto/scattering.nix/network/members
[stars-shield]: https://img.shields.io/github/stars/arunoruto/scattering.nix.svg?style=for-the-badge
[stars-url]: https://github.com/arunoruto/scattering.nix/stargazers
[issues-shield]: https://img.shields.io/github/issues/arunoruto/scattering.nix.svg?style=for-the-badge
[issues-url]: https://github.com/arunoruto/scattering.nix/issues
[Nix-badge]: https://img.shields.io/badge/Nix-5277C3?style=for-the-badge&logo=nixos&logoColor=white
[Nix-url]: https://nixos.org
[Fortran-badge]: https://img.shields.io/badge/Fortran-734F96?style=for-the-badge&logo=fortran&logoColor=white
[Fortran-url]: https://fortran-lang.org
[C-badge]: https://img.shields.io/badge/C-A8B9CC?style=for-the-badge&logo=c&logoColor=white
[C-url]: https://en.cppreference.com/w/c
[Python-badge]: https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white
[Python-url]: https://www.python.org
[Typst-badge]: https://img.shields.io/badge/Typst-239DAD?style=for-the-badge&logo=typst&logoColor=white
[Typst-url]: https://typst.app
[Actions-badge]: https://img.shields.io/badge/GitHub_Actions-2088FF?style=for-the-badge&logo=githubactions&logoColor=white
[Actions-url]: https://github.com/arunoruto/scattering.nix/actions
