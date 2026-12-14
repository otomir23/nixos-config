# dont look here please nothing interesting here!!!!! :p
{ lib, flakeMaintainers, ableton-live, ableton-patcher, expect, edition ? null, liveMajor ? null }: let
  unpatched-ableton = ableton-live.override (lib.filterAttrs (_: v: v != null) { inherit edition liveMajor; });
in (unpatched-ableton
  .override (prev: {
    runCommand = name: params: script: prev.runCommand name params (script + (if lib.strings.hasSuffix "-tree" name then ''
      ${lib.getExe expect} -c '
        spawn ${lib.getExe ableton-patcher}
        expect "1. Patch"                { send "1\r" }
        expect "1. Custom"               { send "1\r" }
        expect "Enter path"              { send "$env(out)/push3_opt/push3/Live\r" }
        expect "Press enter to continue" { send "\\003" }
      '
    '' else ""));
  }))
  .overrideAttrs (prev: {
    meta = (prev.meta or { }) // {
      maintainers = (prev.meta.maintainers or []) ++ [ flakeMaintainers.damir ];
    };
  })
