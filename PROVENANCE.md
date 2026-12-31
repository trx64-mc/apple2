# Provenance of Apple IIe

Where the files of [trx64-mc/apple2](https://github.com/trx64-mc/apple2) come from.

| Path | Source |
|---|---|
| `cores/apple2/` | this repository, started from `cores/example/` of [trx64-mc/core-example](https://github.com/trx64-mc/core-example) by `tools/new_core.py` |
| `host/`, `cores/common/`, `vendor/`, `contract/`, `tools/vivado_lib.tcl` | copies of gateware blocks of [trx64-mc/sdk-foundation](https://github.com/trx64-mc/sdk-foundation) (`trx64mc-cli adopt`, 2026-12-27), not edited; `trx64.sources.toml` names block, original path and SHA-256 of every file. The blocks `large-core-host`, `gideon-io-misc` and `sd-slow` (`blocks/host-platform/sd-slow/`) are those of release kit-0.3.0. `vendor/gideon/`: Gideon Zweijtzer's [1541ultimate](https://github.com/GideonZ/1541ultimate) (`vendor/gideon/VENDOR.md`); `vendor/icepi/`: `vendor/icepi/ORIGIN.md` |
| `ci/`, `tools/`, `tests/`, `vivado/`, `.github/`, `docs/upstream/` | [trx64-mc/sdk-foundation](https://github.com/trx64-mc/sdk-foundation) `platform/repo` with `trx64mc-cli` 0.3.0, before that core-example; `trx64.sources.toml` names the version of each file |
| `runners/`, `.claude/skills/`, `cores/example/` | [trx64-mc/core-example](https://github.com/trx64-mc/core-example) |
| the SDK | not in git: `sdk.pin` names the release of TRX64U MultiCore and its SHA-256 |
| the build, simulation and emulator images | not in git: `ci/images.env` names them by digest |

The core's own files came from TRX64U MultiCore (`cores/apple2/` at its branch `integration`, release 0.3.5) and are copied here, not linked.
The third-party RTL parts, each with its header terms, the sha256 of the pristine file and every change, are listed in `cores/apple2/rtl/NOTICE`:

| Path | Source | Licence as the file states it | Changes |
|---|---|---|---|
| `rtl/src/apple2.vhd`, `timing_generator.vhd`, `video_generator.vhd`, `disk_ii.vhd`, `drive_ii.vhd` | [NanoApple2](https://github.com/MiSTle-Dev/NanoApple2) at commit `4977e0494235cb2f812d71ce78f5ab2cf675747a`: Gyorgy Szombathelyi on Stephen A. Edwards' Apple ][+ | credit lines only; the repository declares GPL v3 | clock enables, no ROM contents (ports), one CPU, new outputs; `drive_ii.vhd` is a bit level engine apart from the stepper process |
| `rtl/src/R65Cx2.vhd` | NanoApple2: A. Daly on Peter Wendrich's FPGA64 | no terms in the file | initial values, RTI stack wrap |
| `rtl/mouse/applemouse.vhd`, `rtl/mouse/pia6821.vhd` | NanoApple2: Gyorgy Szombathelyi; John E. Kent, changes by DarFpga and Slingshot | credit lines; "GNU public license" | enables, ROMs as ports |
| `rtl/mouse/jt6805/` | jt6805 of Jose Tejada (JTCORES) | GPL v3 in every file | inferred RAM and microcode ROM, a declaration order |
| `rtl/roms/hdd.a65` | [Apple-IIgs_MiSTer](https://github.com/MiSTer-devel/Apple-IIgs_MiSTer) at commit `9adbba8622f378253765b7d438b6cbcc4d03fc57`: the AppleWin hard disk controller firmware | GPL v2 or later | two comment lines |
| `rtl/trx/a2_palette_pkg.vhd` | derived from NanoApple2's `vga_controller.vhd` | no terms in the file | palettes as a table |
| `rtl/trx/a2_via6522.vhd` | the 6522 of [trx64-mc/vc20](https://github.com/trx64-mc/vc20) (`cores/vc20/rtl/src/vc20_via6522.vhd`), from [VIC20Nano](https://github.com/MiSTle-Dev/VIC20Nano): Gideon Zweijtzer | GPL 3.0 | IER bit 7, the timers survive a reset, start values |
| `rtl/trx/a2_ay8913.vhd` | the YM2149 of the ZX Next core of TRX64U MultiCore (`cores/zxnext/rtl/audio/ym2149.vhd`), from [ZX_Spectrum_Next_FPGA](https://gitlab.com/SpectrumNext/ZX_Spectrum_Next_FPGA): MikeJ 2005 | BSD style, three conditions | reset value of R7, reads back as an AY-3-8913, start values |
| the other files of `rtl/trx/`, `layer2_apple2.v`, `app/`, `sim/` | written for TRX64U MultiCore | GPL-3.0 | |

`rtl/NOTICE` also lists what was not taken from upstream on purpose.

No ROM, disk image or firmware image is in this repository or in a `.cor` it publishes.
