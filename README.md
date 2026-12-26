# Apple IIe

A core for TRX64U MultiCore on the C64 Ultimate and the Ultimate 64 Elite II (XC7A50T). The core is `cores/apple2/`; its ID register
reads `APL2`.

The Enhanced Apple IIe. State: **experimental**. It is the Apple IIe core of TRX64U MultiCore up to release 0.3.5, built here as a large core
(one flat bitstream with the host, no partition) from version 0.4.0.

What the code does:

- The machine is NanoApple2's Enhanced Apple IIe (65C02, 80 columns, double hi-res, aux RAM in the DDR2) with our glue in `cores/apple2/rtl/trx/`.
- The picture is a frame buffer of 560 x 384 pixels for the host's pixel layer. Settings: `Display` (colour, black and white, green, amber), `Palette`
  (Original, IIgs, AppleWin), `Scanlines`, `Character ROM set`, `System Mode` (PAL or NTSC), `Joystick ports`, `CAPS LOCK`, `LED Load Indicator`.
- Slot 6 is a bit level Disk II with two drives: `.dsk`, `.do`, `.nib`, `.woz`, `.po`, `.2mg`. Slot 7 is a hard disk card with two units: `.hdv`, `.po`, `.2mg`.
  Writes go back to the image. `Create blank DSK` makes a new floppy image.
- The AppleMouse card is in the core.

### ROMs

No ROM is in this repository or in a `.cor`. Put these files into `cores/apple2/roms/` beside `apple2.cor`:

| File | Size | Needed |
|---|---|---|
| `apple2e.rom` | 16,384 | yes; refused when the reset vector at offset `$3FFC` is not `$FA62` |
| `apple2e-video.rom` | 8,192 | yes |
| `diskii.rom` | 256 | for any floppy; a mount is refused without it |

### Keys

The hotkeys are on; the default modifier is `C= + CTRL` (CTRL types on this machine). With it: RESTORE opens the menu, `+` and `-` set the volume,
`R` resets, `J` swaps the joystick ports, `P` changes the picture mode. F5 holds the settings, F7 the tasks (reset, cold start, eject, create blank DSK).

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

Made from [trx64-mc/core-example](https://github.com/trx64-mc/core-example). Its guides are in [docs/upstream/](docs/upstream/); this repository takes its
updates by merging its release tags ([docs/upstream/updates.md](docs/upstream/updates.md)).

## Licence

GPL-3.0 ([LICENSE](LICENSE)). Files copied from elsewhere keep their own notices ([LICENSING.md](LICENSING.md),
[PROVENANCE.md](PROVENANCE.md)).
