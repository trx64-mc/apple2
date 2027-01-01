# Apple IIe

A core for TRX64U MultiCore on the C64 Ultimate and the Ultimate 64 Elite II (XC7A50T or XC7A100T). The core is `cores/apple2/`; its ID register
reads `APL2`.

The Enhanced Apple IIe. State: **experimental**. It is the Apple IIe core of TRX64U MultiCore up to release 0.3.5, built here as a large core
(one flat bitstream with the host, no partition) from version 0.4.0.

What the code does:

- The machine is NanoApple2's Enhanced Apple IIe (65C02, 80 columns, double hi-res, aux RAM in the DDR2) with our glue in `cores/apple2/rtl/trx/`.
- The picture is a frame buffer of 560 x 384 pixels for the host's pixel layer. Settings: `Display` (colour, black and white, green, amber), `Palette`
  (Original, IIgs, AppleWin), `Scanlines`, `Character ROM set`, `System Mode` (PAL or NTSC), `Joystick ports`, `CAPS LOCK`, `LED Load Indicator`,
  `Mockingboard (cold start)` (On, Off), `Mockingboard sound` (Stereo, Mono).
- Slot 6 is a bit level Disk II with two drives: `.dsk`, `.do`, `.nib`, `.woz`, `.po`, `.2mg`. Slot 7 is a hard disk card with two units: `.hdv`, `.po`, `.2mg`.
  Writes go back to the image. `Create blank DSK` makes a new floppy image.
- Slot 4 is a Mockingboard: two 6522 and two AY-3-8913, six voices in stereo.
- The AppleMouse card is in the core.

## New in 0.9.0

- **Apps on F6**: the core's menu has the page `Apps` as soon as an application with a page of its own is installed, for example the terminal (`terminal.u2a`). You add one in the File Browser of the host with **A** (MultiCore 0.4.1).
- **A USB stick comes back** after a failed transfer. Before, one failed read or write gave the stick up until a restart ([#575](https://github.com/Jondalar/TRX64U-MultiCore/issues/575)).
- **`SD` is on the screen only while an SD card is in.**
- Built with SDK 0.13.0. The bitstreams are those of 0.8.0.

## New in 0.8.0

- **Optical sound**: the 3.5 mm audio jack is also an optical S/PDIF output (a mini-TOSLINK cable). It carries the sound of the core.
- **The LEDs of the case** show what you choose in the host's F8 System (`LED 1` to `LED 3`, MultiCore 0.4.1); the core reads the choice when it starts. `Drive` is on while a Disk II motor runs or the hard disk card is served, `Hard disk` at a hard disk access alone. `Audio filter` stays dark: the Apple has none.
- **A steadier picture for capture devices**: the HDMI vertical sync now starts together with a horizontal one.
- **Picture changes**: the pause and the time of the question `Keep this picture?` follow the host's `Sync pause` and `Confirm time` (MultiCore 0.4.1).
- **ROM versions**: the menu names a known dump of the Disk II ROM, and the host's ROM import (F8 System > `Cores and ROMs`, key **I**) finds such a dump under any file name. No file is refused for its checksum.
- **For scripts on the network**: the core describes status panels (the drives, the machine) and its mount and eject operations to clients of its web interface.
- **A folder up** in the Library puts the cursor on the folder you came from.
- **Bug report** in the core's F8 writes the report now. Before, it did nothing ([#563](https://github.com/Jondalar/TRX64U-MultiCore/issues/563)).
- Built with SDK 0.11.0. New bitstreams.

## New in 0.7.0

- **Mockingboard**: a stereo sound card in slot 4, on by default. It is the Mockingboard A: two 6522 with their timer interrupts, two AY-3-8913 (the first left, the second right), no speech chip. Games and music programs that look for a Mockingboard in slot 4 find it. Its sound is mixed with the Apple's speaker.
- **F5, `Mockingboard (cold start)`**: `On` or `Off`. The card is put in or taken out at the next cold start (F1, `Cold start`). With `Off` slot 4 is empty, as in 0.6.0.
- **F5, `Mockingboard sound`**: `Stereo` (the first chip left, the second right) or `Mono` (both chips on both sides). It changes at once.
- **The LEDs of the keyboard board work**: the power lamp, SHIFT LOCK and, with `LED Load Indicator` = `On`, the drive lamp for floppy and hard disk. They stayed dark in 0.6.0.

## New in 0.6.0

- **For both FPGAs**: a release holds one file for a board with the XC7A50T (`apple2.cor`) and one for a board with the XC7A100T (`apple2_100T.cor`), with the same version. F8 System of host 0.4.0 shows the board's FPGA. On the card the name is always `apple2.cor`.
- **`Reset` and `Restart Core`** are the first two rows of F1. `Reset` resets the machine. `Restart Core` starts the core completely new, as from the host's menu: the core, the ROMs and the settings. The files in the media slots stay in. This needs MultiCore 0.4.0; an older host loads the ROMs again and resets the machine. `Reset` is the machine's Ctrl-Reset, as the row `Reset (Ctrl-Reset)` was; `Cold start` stays. The rows `Reload ROMs, cold start` and `Restart core` in F8 are gone.
- **A web page for the running core**: open the board's address in a browser and enter the PIN of the host's page. The page shows the core's menu, media and settings. The PIN and the access key for scripts are the host's, one for all cores built with this change; host 0.4.0 sets them (F8, tab Network).
- **One MultiCore folder**: the core finds the library of the network drives in the MultiCore folder of host 0.4.0, no longer only in the flash.

### ROMs

No ROM is in this repository or in a `.cor`. Put these files into `cores/apple2/roms/` beside `apple2.cor`:

| File | Size | Needed |
|---|---|---|
| `apple2e.rom` | 16,384 | yes; refused when the reset vector at offset `$3FFC` is not `$FA62` |
| `apple2e-video.rom` | 8,192 | yes |
| `diskii.rom` | 256 | for any floppy; a mount is refused without it |

### Keys

The hotkeys are on; the default modifier is `C= + CTRL` (CTRL types on this machine). With it: RESTORE opens the menu, `+` and `-` set the volume,
`R` resets, `J` swaps the joystick ports, `P` changes the picture mode. F5 holds the settings, F1 the tasks (reset, restart, cold start, eject, create blank DSK).

### Issues

Report problems with this core in the [issues of TRX64U MultiCore](https://github.com/Jondalar/TRX64U-MultiCore/issues), not in this repository.

## Get it

The pipeline publishes `apple2.cor` as the pre-release `apple2-<sha8>` of every push to `main`
([releases](https://github.com/trx64-mc/apple2/releases)). Copy it to `cores/` on the USB stick or the SD card and start it from the MultiCore
host menu. `manifest.json` and `SHA256SUMS` beside it give its SHA-256.

## Build

[BUILD.md](BUILD.md).

## Contribute

[CONTRIBUTING.md](CONTRIBUTING.md).

## Based on

Made from [trx64-mc/core-example](https://github.com/trx64-mc/core-example). Its guides are in [docs/upstream/](docs/upstream/); nothing is merged from it
any more. `cores/<core>/stage.toml` lists every file a bitstream is built from, `trx64.sources.toml` names the source of each; newer blocks, scripts and SDKs come
with `trx64mc-cli` ([docs/upstream/both-parts.md](docs/upstream/both-parts.md)).

## Licence

GPL-3.0 ([LICENSE](LICENSE)). Files copied from elsewhere keep their own notices ([LICENSING.md](LICENSING.md),
[PROVENANCE.md](PROVENANCE.md)).
