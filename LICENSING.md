# Licensing of Apple IIe

This repository is licensed under the GNU General Public License version 3 ([LICENSE](LICENSE)), as TRX64U MultiCore and
[trx64-mc/core-example](https://github.com/trx64-mc/core-example) are.

Files copied from elsewhere keep their own notices:

| Files | Licence |
|---|---|
| `vendor/gideon/` | Gideon Zweijtzer's 1541ultimate: GPL-3.0 |
| `host/hdmi_enc/`, `vendor/icepi/` | hdl-util/hdmi: MIT or Apache-2.0 (the licence files beside them) |
| the other files of `host/`, `vendor/`, `cores/common/`, `contract/` (from [trx64-mc/sdk-foundation](https://github.com/trx64-mc/sdk-foundation), `trx64.sources.toml`), `ci/`, `tools/`, `tests/` | TRX64U MultiCore and [trx64-mc/core-example](https://github.com/trx64-mc/core-example): GPL-3.0 |
| `cores/apple2/` | GPL-3.0 unless a file says otherwise |

Rows of `cores/apple2/` under another licence (details and sha256 in `cores/apple2/rtl/NOTICE`):

| Files | Licence |
|---|---|
| `cores/apple2/rtl/src/`, `rtl/mouse/applemouse.vhd` | NanoApple2: no licence text in the files; the repository declares GPL v3, and we treat the files so |
| `cores/apple2/rtl/mouse/pia6821.vhd` | John E. Kent: "adheres to the GNU public license" |
| `cores/apple2/rtl/mouse/jt6805/` | Jose Tejada: GPL v3 |
| `cores/apple2/rtl/roms/hdd.a65` | AppleWin hard disk controller firmware: GPL v2 or later |
| `cores/apple2/rtl/trx/a2_via6522.vhd` | Gideon Zweijtzer: "GPL 3.0" (in the header) |
| `cores/apple2/rtl/trx/a2_ay8913.vhd` | MikeJ: BSD style, three conditions (in the header) |

A rights holder who sees a problem with a part listed here can write to this repository's issues; the part is removed.

A `.cor` holds a bitstream made with AMD Vivado from these sources and an app linked from the SDK of TRX64U MultiCore.
