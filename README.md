# airdrop

A command-line AirDrop client for macOS and jailbroken iOS. Discover nearby AirDrop devices and send files or URLs to them straight from the terminal.

## Requirements

- macOS, or a jailbroken iOS device (arm64)

The binary is signed with the entitlements in `ent.xml`, which grant access to the private AirDrop discovery APIs in `Sharing.framework`.

## Building

```sh
make
```

The same `make` command works on both macOS and iOS. It compiles `src/main.m`, links it against the `Sharing.framework/Sharing.tbd` stub in this repository, strips the binary, and signs it with `ent.xml`. The output is `./airdrop`.

`Sharing.framework` is a private framework, so the SDKs don't ship a stub to link against. `Sharing.tbd` is hand-crafted to work when building for both macOS and iOS, and exports only the symbols this tool needs.

To remove the build output:

```sh
make clean
```

## Usage

```
airdrop scan
airdrop send <receiver> <file-or-url> [file-or-url ...]
```

### Discover nearby devices

`scan` listens for AirDrop devices for about one second and prints every device it finds:

```console
$ airdrop scan
name: 'My MacBook Pro', id: '01234567-89AB-CDEF-0123-456789ABCDEF'
```

Each device has two identifiers:

| Field  | Description                                                      |
| ------ | ---------------------------------------------------------------- |
| `name` | The device's display name, as shown in the AirDrop share sheet.  |
| `id`   | A stable identifier for the device.                              |

### Send files

`send` takes the receiver (either its `name` or its `id` from `scan`), followed by one or more items to send:

```sh
airdrop send 01234567-89AB-CDEF-0123-456789ABCDEF photo.png notes/report.pdf
```

- Arguments that match an existing path are sent as files.
- Any other argument is sent as a URL, and must include a scheme (for example `https://example.com` or `github://`).

Transfer progress is printed in bytes as the transfer runs. The command exits once the transfer finishes, and returns a non-zero status if it is declined or fails.

### Tip: aliases for devices you use often

A device's `id` stays the same over time, so you can define a shell alias for each device you send to regularly:

```sh
alias macdrop='airdrop send 01234567-89AB-CDEF-0123-456789ABCDEF'

macdrop archive.zip
```

## Acknowledgements

This project is based on the unfinished `airdrop` implementation in [netctl](https://github.com/ProcursusTeam/netctl/tree/main/airdrop) by the Procursus Team.

## License

Distributed under the BSD 2-Clause License. See [`LICENSE`](LICENSE) for details.
