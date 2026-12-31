{ lib, stdenvNoCC, python3, installShellFiles, makeWrapper, glib, gvfs, fzf, poppler-utils }:

stdenvNoCC.mkDerivation {
  pname = "supernote-sync";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./completion.bash
      (lib.fileset.fileFilter (file: file.hasExt "py") ./.)
    ];
  };

  nativeBuildInputs = [ installShellFiles makeWrapper python3 glib ];

  doCheck = true;
  checkPhase = ''
    HOME=$TMPDIR python3 -m unittest discover -s tests -t .
  '';

  installPhase = ''
    mkdir -p $out/lib $out/bin
    cp -r supernote_sync $out/lib/
    makeWrapper ${python3.interpreter} $out/bin/sn \
      --add-flags "-m supernote_sync" \
      --prefix PYTHONPATH : $out/lib \
      --prefix PATH : ${lib.makeBinPath [ glib fzf poppler-utils ]} \
      --prefix GIO_EXTRA_MODULES : ${gvfs}/lib/gio/modules
    installShellCompletion --bash --name sn completion.bash
  '';

  meta.mainProgram = "sn";
}
