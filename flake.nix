{
  description = "Light-scattering codes with Nix: ADDA, MSTM, FaSTMM2";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAll = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
    in
    {
      packages = forAll (pkgs: rec {
        adda = pkgs.callPackage ./pkgs/adda.nix { };
        adda-mpi = adda.override { target = "mpi"; };
        adda-ocl = adda.override { target = "ocl"; };
        adda-estimate = adda.override { fftwPlanner = "FFTW_ESTIMATE"; };
        mstm = pkgs.callPackage ./pkgs/mstm.nix { };
        mstm-serial = mstm.override { enableMPI = false; };
        fastmm2 = pkgs.callPackage ./pkgs/fastmm2.nix { };
        # No fused multiply-add contraction: does ARM then match x86 bit for bit?
        fastmm2-nofma = fastmm2.overrideAttrs { NIX_CFLAGS_COMPILE = "-ffp-contract=off"; };
        # libgfortran's matmul picks AVX2/AVX-512 kernels on Intel and avx128_fma3 on AMD.
        # Route matmul through (OpenBLAS) zgemm instead: does AMD then match Intel?
        fastmm2-extblas = fastmm2.overrideAttrs {
          NIX_CFLAGS_COMPILE = "-fexternal-blas -fblas-matmul-limit=1";
        };
        python = pkgs.python3.withPackages (ps: [ ps.h5py ps.numpy ]);
        default = adda;
      });

      checks = forAll (
        pkgs:
        import ./bench {
          inherit pkgs;
          packages = self.packages.${pkgs.stdenv.hostPlatform.system};
        }
      );

      devShells = forAll (pkgs: {
        default = pkgs.mkShell {
          packages = with self.packages.${pkgs.stdenv.hostPlatform.system}; [
            adda
            mstm
            fastmm2
          ];
        };
      });
    };
}
