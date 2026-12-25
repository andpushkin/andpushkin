# Hi, I'm andpushkin

I build systems software and tools, mostly in Rust, with some C, C++ and Go:
desktop apps, filesystems, embedded firmware and Linux on unusual hardware.

## Projects

| Project | What it is | Built with |
|---|---|---|
| [**fastcnsl**](https://github.com/andpushkin/fastcnsl) | GPU-accelerated terminal for Windows, Linux and macOS. Marks every search match on screen, colours source code you `cat`, and shows when each line appeared. [Website](https://andpushkin.github.io/fastcnsl/) | Rust |
| [**fastumpl**](https://github.com/andpushkin/fastumpl) | Desktop editor for UML class diagrams that lays them out for you with as few line crossings as possible. Opens PlantUML and exports to PlantUML and Mermaid. [Website](https://andpushkin.github.io/fastumpl/) | Rust |
| [**squeezefs**](https://github.com/andpushkin/squeezefs) | Compressing layer over any Linux directory. Files are saved at disk speed, then compressed with zstd while the processor is idle. [Website](https://andpushkin.github.io/squeezefs/) | Rust, FUSE |
| [**frogterm**](https://github.com/andpushkin/frogterm) | Firmware that turns a colour e-paper display (Seeed reTerminal E1002) into a photo frame with calendar and weather. Comes with a PC emulator. [Install from the browser](https://andpushkin.github.io/frogterm/) | Rust, ESP32-S3 |
| [**s20fe-play**](https://github.com/andpushkin/s20fe-play) | Turns a Samsung Galaxy S20 FE 5G into an Ubuntu home server on a [mainline-based kernel](https://github.com/andpushkin/linux-s20fe5g). | Shell, Docker, Linux kernel |

Smaller ones:

- [**dnssniffer**](https://github.com/andpushkin/dnssniffer): captures and decodes DNS traffic on a network interface (C)
- [**timeoutfs**](https://github.com/andpushkin/timeoutfs): a FUSE filesystem that deletes files after a set time (C++)

## More

[andpushkin.com](https://andpushkin.com) · [All repositories](https://github.com/andpushkin?tab=repositories)

<sub>This repository also holds the source of andpushkin.com, licensed under [AGPL-3.0](LICENSE).</sub>
