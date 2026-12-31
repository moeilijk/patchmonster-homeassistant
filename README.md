# PatchMonster add-ons for Home Assistant

The add-on "PatchMonster agent" reports the Supervisor, Core, the OS, plugins and add-ons of a Home Assistant installation to a PatchMonster server, with the updates that are available for them. From the server you can install those updates and reboot the machine. PatchMonster is a fork of PatchMon.

No backup is made before an update, and an update cannot be undone from PatchMonster.

PatchMonster itself is described at [patchmonster.nl](https://patchmonster.nl); its source code is at [github.com/moeilijk/patchmonster](https://github.com/moeilijk/patchmonster).

## Requirements

- Home Assistant with Supervisor 2026.12.0 or later.
- amd64 or aarch64.
- A PatchMonster server, version 0.2.0 or later. The address the add-on uses has to be listed in the server's `CORS_ORIGIN`.

## Installing

1. In PatchMonster 0.2.1 or later, add a host and choose Home Assistant. The window shows the values the add-on needs, each with a copy button: the server URL, the API ID, the API key and, for a server with a self-signed certificate, the TLS pin. The API key is shown only once. For a host you already added, open its page, press "Deploy Agent", choose the tab "API Credentials" and press "Regenerate". The shell commands shown there do not work on Home Assistant OS.
2. In Home Assistant, which calls add-ons "apps", open the App store, choose "Repositories" and add `https://github.com/moeilijk/patchmonster-homeassistant`.
3. Install "PatchMonster agent".
4. Fill in the configuration and start the add-on. The field for the TLS pin is hidden until you turn on "Show unused optional configuration options". Without the pin, the log of a server with a self-signed certificate shows `curl: (60) ... self-signed certificate`.

At the first start the add-on downloads the agent from your PatchMonster server and checks its SHA-256. Later the agent updates itself from that server. The add-on itself is not listed among the updates in PatchMonster; update it in Home Assistant.

## Configuration

| Option | Meaning |
|---|---|
| `server_url` | Address of the server, starting with `http://` or `https://` |
| `api_id` | API ID of the host |
| `api_key` | API key of the host |
| `tls_pin` | Optional. The server's key, `sha256//...` |
| `remote_actions` | On by default. Turned off, the agent only reports |

### tls_pin

A PatchMonster server without a certificate of your own uses a self-signed one. No certificate authority vouches for it, so the add-on cannot verify it and does not connect. `tls_pin` tells the add-on which key belongs to your server; it then accepts that key and no other. Step 1 says where PatchMonster shows the pin.

For such a server, set `server_url` to `https://...` and fill in `tls_pin`. A certificate that the add-on can verify needs no pin.

An `http://` address only works while the server still answers plain HTTP. A new PatchMonster installation does not: the add-on log then shows `HTTPS required`.

## License

AGPL-3.0, see `LICENSE`.
