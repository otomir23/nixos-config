{ buildGoModule, fetchFromGitHub, flakeMaintainers }: buildGoModule {
  pname = "ableton-patcher";
  version = "2026-12-04";

  src = fetchFromGitHub {
    owner = "unspok3n";
    repo = "ableton-patcher";
    rev = "f8ead2141bb7f0857c574cbc2cb215f1db040b70";
    hash = "sha256-APekE/FhU/m+ipVHCN5V65NS1p9fQ3Y7zQKnd1WoKOo=";
  };
  subPackages = [ "cmd/ableton-patcher" ];

  patchPhase = ''
    runHook prePatch
    sed -i s/ExecutableDirFilePath/WorkingDirFilePath/g cmd/ableton-patcher/interactions.go
    runHook postPatch
  '';

  vendorHash = null;

  meta = {
    description = "Customizable license key patcher & keygen for Ableton Live with an auto installation search";
    homepage = "https://github.com/unspok3n/ableton-patcher/";
    mainProgram = "ableton-patcher";
    maintainers = [ flakeMaintainers.damir ];
  };
}
