{
  stdenv,
  lib,
  fetchFromGitHub,
  which,
  gfortran,
  fftw,
  mpi,
  opencl-headers,
  ocl-icd,
  clfft,

  target ? "seq",
  # FFTW_MEASURE (upstream default) times candidate FFT algorithms at run time,
  # so two runs can pick different ones and differ in the last bits.
  # FFTW_ESTIMATE picks by heuristics only: same plan, same numbers.
  fftwPlanner ? "FFTW_MEASURE",
  # extra ADDA make OPTIONS, e.g. [ "DEBUG" ] or [ "FFT_TEMPERTON" ]
  extraOptions ? [ ],
  # target ? "mpi",
  # target ? "ocl",
}:
let
  binaryName =
    if target == "seq" then
      "adda"
    else if target == "mpi" then
      "adda_mpi"
    else if target == "ocl" then
      "adda_ocl"
    else
      throw "Unknown target: ${target}";
  options = builtins.concatStringsSep " " (
    # OCL_BLAS needs clblas, which nixpkgs removed (unmaintained upstream)
    [ "NO_GITHASH" ] ++ extraOptions
  );
  flags = builtins.concatStringsSep " " (
    # create a list of name-value pairs for make flags
    lib.attrsets.mapAttrsToList (name: value: "${name}=${value}") {
      COMPILER = "gnu";
      OPTIONS = ''"${options}"'';
      FORT_LIB_PATH = "${gfortran.cc}/lib";
    }
    ++ [ target ] # append target to the end of the generated list, no name-value pair
  );
in
stdenv.mkDerivation (finalAttrs: {
  pname = binaryName;
  # version = "1.4.0";
  version = "1.5.0-alpha3-unstable-2026-03-30";

  src = fetchFromGitHub {
    owner = "adda-team";
    repo = finalAttrs.pname;
    rev = "8f550a7786bd4cff5abf3cb2f2180690a08e1157";
    hash = "sha256-Z5NgD3bkmeYhfMGGPZSSdNXEk9UggCGdwE/G9pdJuDk=";
    # tag = "v${finalAttrs.version}";
    # hash = "sha256-mGCWrmdut3sgWATo/Y0HCVlA67425lH8n2A1RdL7Kzg=";
  };

  nativeBuildInputs = [
    which
    gfortran
  ];

  buildInputs = [
    fftw
  ]
  ++ (lib.optionals (target == "mpi") [
    mpi
  ])
  ++ (lib.optionals (target == "ocl") [
    opencl-headers
    ocl-icd
    clfft
  ]);

  postPatch = lib.optionalString (fftwPlanner != "FFTW_MEASURE") ''
    substituteInPlace src/fft.c \
      --replace-fail "define PLAN_FFTW FFTW_MEASURE" "define PLAN_FFTW ${fftwPlanner}"
  '';

  dontStrip = builtins.elem "DEBUG" extraOptions;

  preBuild = ''
    makeFlagsArray+=(${flags})
  ''
  # The Makefile hard-codes CC := gcc. On Darwin the gfortran wrapper puts a real GCC first
  # on PATH, whose stack argument layout differs from Apple's arm64 ABI that clang (and thus
  # FFTW) uses: fftw_plan_many_dft then reads sign=32, flags=0, returns NULL, and ADDA
  # segfaults in the D-matrix FFT. Compile the C/C++ parts with the stdenv compiler instead.
  + lib.optionalString stdenv.hostPlatform.isDarwin ''
    makeFlagsArray+=(CC=$CC CCPP=$CXX)
  '' + ''
    cd src/
  '';

  installPhase = ''
    runHook preInstall

    install "${target}/${binaryName}" -Dm755 -t "$out"/bin

    runHook postInstall
  '';

  meta = with lib; {
    homepage = "https://github.com/adda-team/adda";
    description = "light scattering simulator based on the discrete dipole approximation";
    license = licenses.gpl3;
    platforms = platforms.unix;
    maintainers = with maintainers; [ arunoruto ];
    mainProgram = binaryName;
  };
})
