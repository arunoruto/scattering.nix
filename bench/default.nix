# Small, fixed scattering problems. Each output holds an exact digest of every
# result number (digest.txt) and its SHA-256 (sha256.txt); raw files with logs
# and timestamps stay in the build directory.
# Compare sha256.txt between machines; `nix build --rebuild` checks one machine.
{ pkgs, packages }:
let
  py = packages.python;
  bench =
    name: tools: script:
    pkgs.runCommand "bench-${name}"
      {
        nativeBuildInputs = [ py ] ++ tools;
        OMP_NUM_THREADS = "1";
      }
      ''
        ${script}
        mkdir -p $out
        python ${./digest.py} $files > $out/digest.txt
        sha256sum $out/digest.txt | cut -d' ' -f1 > $out/sha256.txt
        echo "${name}: $(cat $out/sha256.txt)"
      '';
in
{
  # Single sphere, DDA, 16 dipoles per diameter.
  bench-adda = bench "adda" [ packages.adda ] ''
    adda -shape sphere -size 2 -lambda 1 -m 1.6 0.01 -grid 16 -dir adda
    files="adda/mueller adda/CrossSec-Y"
  '';

  # Same run with FFTW's heuristic planner instead of the timed one.
  bench-adda-estimate = bench "adda-estimate" [ packages.adda-estimate ] ''
    adda -shape sphere -size 2 -lambda 1 -m 1.6 0.01 -grid 16 -dir adda
    files="adda/mueller adda/CrossSec-Y"
  '';

  # 100-sphere fractal aggregate (MSTM example frac_agg.pos), fixed orientation.
  bench-mstm = bench "mstm" [ packages.mstm-serial ] ''
    python ${./geometry.py} ${./frac_agg.pos}
    mstm mstm.inp > mstm.log
    files="mstm.dat"
  '';

  # Same aggregate with FaSTMM2 (MLFMM-accelerated T-matrix), fixed orientation.
  bench-fastmm2 = bench "fastmm2" [ packages.fastmm2 ] ''
    python ${./geometry.py} ${./frac_agg.pos}
    FaSTMM2 -geometry_file geometry.h5 -k 1.0 -N_theta 181 -N_phi 2 -N_ave 0 \
      -S_out mueller.h5 -J_out jones.h5 > fastmm2.log
    files="mueller.h5"
  '';

  bench-fastmm2-nofma = bench "fastmm2-nofma" [ packages.fastmm2-nofma ] ''
    python ${./geometry.py} ${./frac_agg.pos}
    FaSTMM2 -geometry_file geometry.h5 -k 1.0 -N_theta 181 -N_phi 2 -N_ave 0 \
      -S_out mueller.h5 -J_out jones.h5 > fastmm2.log
    files="mueller.h5"
  '';

  bench-fastmm2-extblas = bench "fastmm2-extblas" [ packages.fastmm2-extblas ] ''
    python ${./geometry.py} ${./frac_agg.pos}
    FaSTMM2 -geometry_file geometry.h5 -k 1.0 -N_theta 181 -N_phi 2 -N_ave 0 \
      -S_out mueller.h5 -J_out jones.h5 > fastmm2.log
    files="mueller.h5"
  '';
}
