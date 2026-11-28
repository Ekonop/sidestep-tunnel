FROM alpine:3.22 AS fetch

ARG SING_BOX_VERSION=1.14.6
ARG TARGETARCH=amd64

RUN apk add --no-cache ca-certificates curl tar
RUN case "$TARGETARCH" in \
      amd64) asset="sing-box-${SING_BOX_VERSION}-linux-amd64-musl.tar.gz" ;; \
      arm64) asset="sing-box-${SING_BOX_VERSION}-linux-arm64-musl.tar.gz" ;; \
      *) echo "unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
    esac \
 && curl -fsSL --retry 3 --retry-delay 2 \
      "https://github.com/SagerNet/sing-box/releases/download/v${SING_BOX_VERSION}/${asset}" \
      -o /tmp/sing-box.tar.gz \
 && mkdir -p /out \
 && tar -xzf /tmp/sing-box.tar.gz -C /out --strip-components=1 \
 && chmod 0755 /out/sing-box

FROM alpine:3.22
RUN apk add --no-cache ca-certificates tzdata gettext \
 && addgroup -S singbox && adduser -S -G singbox -h /home/singbox singbox
COPY --from=fetch /out/sing-box /usr/local/bin/sing-box
COPY config.socks.template.json /usr/local/share/sing-box/config.template.json
COPY entrypoint.sh /usr/local/bin/sidestep-client-entrypoint
COPY LICENSE-sing-box.txt /usr/local/share/licenses/sing-box-LICENSE.txt
RUN chmod 0755 /usr/local/bin/sing-box /usr/local/bin/sidestep-client-entrypoint \
 && mkdir -p /home/singbox && chown -R singbox:singbox /home/singbox
USER singbox
WORKDIR /home/singbox
EXPOSE 1080
HEALTHCHECK --interval=15s --timeout=3s --start-period=8s --retries=3 \
  CMD nc -z 127.0.0.1 1080 || exit 1
ENTRYPOINT ["/usr/local/bin/sidestep-client-entrypoint"]
