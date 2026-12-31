FROM ghcr.io/home-assistant/base:3.25-2026.12.0

COPY run.sh /run.sh
RUN chmod 0755 /run.sh

LABEL \
    io.hass.version="0.4.4" \
    io.hass.type="app" \
    io.hass.arch="aarch64|amd64"

CMD [ "/run.sh" ]
