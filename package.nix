{
  lib,
  stdenv,
  fetchFromGitHub,
  makeWrapper,
  bash,
  ocl-icd,
  level-zero,
  intel-compute-runtime,
  curl,
  libidn2,
}:

stdenv.mkDerivation rec {
  pname = "inferzero";
  version = "2026.12.01.04";

  src = fetchFromGitHub {
    owner = "rizagp";
    repo = "inferzero";
    rev = version;
    hash = "sha256-Nd8Q7/4cJGVXmfusxZsg8SlDt1z66ORi4JjxyGDSqBs=";
  };

  nativeBuildInputs = [ bash makeWrapper ];

  buildPhase = ''
    runHook preBuild
    bash ./build.sh runz serverz
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    install -Dm755 bin/runz "$out/libexec/inferzero/runz"
    install -Dm755 bin/serverz "$out/libexec/inferzero/serverz"

    mkdir -p "$out/bin" "$out/share/inferzero/zero"
    cp -r zero/kernels "$out/share/inferzero/zero/kernels"
    cp -r webui "$out/share/inferzero/webui"
    # The server reads options.tsv; draft-vocab/ is used by opt-in MTP drafting.
    cp -r scripts "$out/share/inferzero/scripts"

    # Both programs read kernel files relative to the working directory.
    # Use absolute model paths when invoking these wrappers.
    for program in runz serverz; do
      makeWrapper "$out/libexec/inferzero/$program" "$out/bin/$program" \
        --chdir "$out/share/inferzero" \
        --prefix LD_LIBRARY_PATH : \
          "${lib.makeLibraryPath [ ocl-icd level-zero intel-compute-runtime curl libidn2 ]}"
    done

    runHook postInstall
  '';

  meta = {
    description = "Local LLM inference engine for Intel Arc GPUs";
    homepage = "https://github.com/rizagp/inferzero";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "serverz";
  };
}
