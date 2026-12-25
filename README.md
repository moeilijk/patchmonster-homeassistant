# PatchMonster add-ons for Home Assistant

The add-on "PatchMonster agent" reports the Supervisor, Core, the OS, plugins and add-ons of a Home Assistant installation to a PatchMonster server, with the updates that are available for them. From the server you can install those updates and reboot the machine. PatchMonster is a fork of PatchMon.

No backup is made before an update, and an update cannot be undone from PatchMonster.

## Requirements

- Home Assistant with Supervisor 2026.12.0 or later.
- amd64 or aarch64.
- A PatchMonster server, version 0.2.0 or later. The address the add-on uses has to be listed in the server's `CORS_ORIGIN`.

## Installing

1. In PatchMonster, add a host, or open the host you already added. Press "Deploy Agent" if "Host Setup" does not open by itself. The shell commands shown there do not work on Home Assistant OS; you only take three values from that window:
   - tab "API Credentials": press "Regenerate", then copy the API ID and the API key. They are shown only once.
   - tab "Quick Install", only for a server with a self-signed certificate: the TLS pin is the `sha256//...` after `--pinnedpubkey` in the command.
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
| `skip_ssl_verify` | Off by default. Turned on, the server's certificate is not checked |

### tls_pin

A PatchMonster server without a certificate of your own uses a self-signed one. No certificate authority vouches for it, so the add-on cannot verify it and does not connect. `tls_pin` tells the add-on which key belongs to your server; it then accepts that key and no other. Step 1 says where PatchMonster shows the pin.

For such a server, set `server_url` to `https://...` and fill in `tls_pin`. A certificate that the add-on can verify needs no pin.

An `http://` address only works while the server still answers plain HTTP. A new PatchMonster installation does not: the add-on log then shows `HTTPS required`.

## License

AGPL-3.0, see `LICENSE`.
