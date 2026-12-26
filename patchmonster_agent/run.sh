#!/usr/bin/with-contenv bash
# shellcheck shell=bash
# The agent is not part of the image. It comes from the PatchMonster server on
# the first start, lives on /data, and updates itself from that server.
set -u

OPTIONS=/data/options.json
CONFIG=/data/config.yml
AGENT=/data/bin/patchmonster-agent

log() { echo "[patchmonster-addon] $*"; }
option() { jq -r --arg name "$1" '.[$name] // empty' "$OPTIONS"; }

umask 077
mkdir -p /data/bin
# An agent fetched under the old name keeps running under the new one.
if [ -x /data/bin/patchmon-agent ] && [ ! -e "$AGENT" ]; then mv /data/bin/patchmon-agent "$AGENT"; fi
# Files and paths that still carry the old name get the new one.
if [ -f "$CONFIG" ]; then
    sed -i -e 's#/etc/patchmon/#/etc/patchmonster/#g' -e 's#patchmon-agent\.log#patchmonster-agent.log#g' "$CONFIG"
fi
for old in /data/logs/patchmon-agent*; do
    [ -e "$old" ] && mv -n "$old" "/data/logs/patchmonster-agent${old#/data/logs/patchmon-agent}"
done
rm -f /data/bin/patchmon-agent.backup.*
# The agent's default paths are under /etc/patchmonster; the image keeps nothing.
rm -rf /etc/patchmonster
ln -s /data /etc/patchmonster

child=
trap 'if [ -n "$child" ]; then kill -TERM "$child" 2>/dev/null; wait "$child"; fi; exit 0' TERM INT

pause() {
    sleep "$1" &
    child=$!
    wait "$child"
    child=
}

# download fetches the agent with the credentials of the host and keeps it only
# when it has the hash the server names. The credentials go to curl on stdin,
# so they are in no command line.
download() {
    local server arch tls=() headers info hash pin saved status
    server=$(option server_url)
    server=${server%/}
    case "$server" in
        http://* | https://*) ;;
        *) log "server_url is missing"; return 1 ;;
    esac
    case "$(uname -m)" in
        x86_64) arch=amd64 ;;
        aarch64) arch=arm64 ;;
        *) log "no agent for $(uname -m)"; return 1 ;;
    esac
    [ "$(option skip_ssl_verify)" = "true" ] && tls=(--insecure)
    # A server with its own certificate is trusted by its key and nothing else.
    # The server replaces that key now and then; the agent writes the new pin
    # to config.yml, so both are accepted.
    pin=$(option tls_pin)
    saved=$(sed -n 's/^tls_pin: *//p' "$CONFIG" 2>/dev/null | tr -d "\"'")
    [ -n "$pin" ] && tls=(--insecure --pinnedpubkey "$pin${saved:+;$saved}")
    headers=$(printf 'X-API-ID: %s\nX-API-KEY: %s\n' "$(option api_id)" "$(option api_key)")

    info=$(curl --silent --show-error --fail-with-body "${tls[@]}" --max-time 60 -H @- \
        "$server/api/v1/hosts/agent/version?arch=$arch&os=linux" <<<"$headers")
    status=$?
    if [ "$status" -ne 0 ]; then
        # What the server says, such as that its address is not the configured one.
        [ -n "$info" ] && log "the server answered: ${info:0:300}"
        # 60: curl cannot verify the certificate.
        if [ "$status" -eq 60 ] && [ -z "$pin" ]; then
            log "the server has its own certificate: fill in tls_pin. Home Assistant shows that field under \"Show unused optional configuration options\"; the pin is the sha256//... after --pinnedpubkey in PatchMonster's install command"
        fi
        return 1
    fi
    hash=$(jq -r '.hash // empty' <<<"$info")
    [ -n "$hash" ] || { log "the server named no hash for the agent"; return 1; }

    curl --silent --show-error --fail "${tls[@]}" --max-time 600 --max-filesize 104857600 \
        -H @- -o "$AGENT.download" \
        "$server/api/v1/hosts/agent/download?arch=$arch&os=linux" <<<"$headers" || return 1
    if [ "$(sha256sum "$AGENT.download" | cut -d' ' -f1)" != "$hash" ]; then
        rm -f "$AGENT.download"
        log "the downloaded agent does not have the hash the server named"
        return 1
    fi
    chmod 0755 "$AGENT.download"
    mv "$AGENT.download" "$AGENT"
}

# The socket is there from Supervisor 2026.12.0 on; the agent has no other way.
while [ ! -S "${SUPERVISOR_SOCKET:-}" ]; do
    log "this add-on needs Home Assistant Supervisor 2026.12.0 or later: update the Supervisor, then restart the add-on"
    pause 3600
done

while true; do
    # A binary that cannot even say its version is fetched again.
    if ! "$AGENT" --version >/dev/null 2>&1; then
        log "fetching the agent from the server"
        if ! download; then
            log "could not fetch the agent, next try in 60 seconds"
            pause 60
            continue
        fi
    fi
    if ! "$AGENT" addon-setup --config "$CONFIG"; then
        log "the options are not usable, next try in 60 seconds"
        pause 60
        continue
    fi
    "$AGENT" serve --config "$CONFIG" &
    child=$!
    wait "$child"
    status=$?
    child=
    log "the agent ended with status $status, starting it again in 5 seconds"
    pause 5
done
