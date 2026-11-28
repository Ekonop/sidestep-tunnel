FROM alpine:3.22 AS fetch

ARG XRAY_VERSION=v26.11.9
ARG TARGETARCH=amd64

RUN apk add --no-cache ca-certificates curl unzip
RUN case "$TARGETARCH" in \
      amd64) asset="Xray-linux-64.zip" ;; \
      arm64) asset="Xray-linux-arm64-v8a.zip" ;; \
      *) echo "unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
    esac \
 && curl -fsSL --retry 3 --retry-delay 2 \
      "https://github.com/XTLS/Xray-core/releases/download/${XRAY_VERSION}/${asset}" \
      -o /tmp/xray.zip \
 && mkdir -p /out \
 && unzip -q /tmp/xray.zip -d /out \
 && chmod 0755 /out/xray

FROM alpine:3.22

RUN apk add --no-cache ca-certificates tzdata gettext \
 && addgroup -S xray \
 && adduser -S -G xray -h /home/xray xray

COPY --from=fetch /out/xray /usr/local/bin/xray
COPY --from=fetch /out/geoip.dat /usr/local/share/xray/geoip.dat
COPY --from=fetch /out/geosite.dat /usr/local/share/xray/geosite.dat
COPY config.template.json /usr/local/share/xray/config.template.json
COPY config.test.template.json /usr/local/share/xray/config.test.template.json
COPY entrypoint.sh /usr/local/bin/sidestep-entrypoint
COPY LICENSE-Xray.txt /usr/local/share/licenses/Xray-LICENSE.txt

RUN chmod 0755 /usr/local/bin/xray /usr/local/bin/sidestep-entrypoint \
 && mkdir -p /home/xray \
 && chown -R xray:xray /home/xray

ENV XRAY_LOCATION_ASSET=/usr/local/share/xray

USER xray
WORKDIR /home/xray
EXPOSE 8443

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD nc -z 127.0.0.1 "${PORT:-8443}" || exit 1

ENTRYPOINT ["/usr/local/bin/sidestep-entrypoint"]
