FROM ghcr.io/home-assistant/base:3.24-2026.11.1

COPY run.sh /run.sh
RUN chmod 0755 /run.sh

LABEL \
    io.hass.version="0.3.1" \
    io.hass.type="app" \
    io.hass.arch="aarch64|amd64"

CMD [ "/run.sh" ]
