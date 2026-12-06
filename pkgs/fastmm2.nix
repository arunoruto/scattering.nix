{
  lib,
  stdenv,
  fetchFromBitbucket,
  cmake,
  blas,
  lapack,
  gfortran,
  hdf5-fortran,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "fastmm2";
  version = "0-unstable-2026-11-13";

  src = fetchFromBitbucket {
    owner = "planetarysystemresearch";
    repo = "FaSTMM2";
    rev = "e52b9f18008a16db30c5d379dccc9892080e03a9";
    hash = "sha256-rb2csgPpY55GrHhGLaH/Pgl7uPzPw8Pjm9Otv19bIaY=";
  };

  cmakeDir = "../src";
  cmakeFlags = [
    "--no-warn-unused-cli"
    (lib.cmakeFeature "CMAKE_POLICY_VERSION_MINIMUM" "3.5")
  ];

  nativeBuildInputs = [
    cmake
    gfortran
  ];

  buildInputs = [
    blas
    lapack
    hdf5-fortran
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    cp FaSTMM2 $out/bin/

    runHook postInstall
  '';

  doInstallCheck = true;

  installCheckPhase = ''
    runHook preInstallCheck

    echo "Running binary sanity check..."

    $out/bin/FaSTMM2 2>&1 | grep "Cannot find file:geometry.h5" > /dev/null

    echo "Sanity check passed!"

    runHook postInstallCheck
  '';

  meta = {
    description = "Fast Superposition T-Matrix Method";
    homepage = "https://bitbucket.org/planetarysystemresearch/fastmm2";
    # license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ arunoruto ];
    mainProgram = "FaSTMM2";
  };
})
