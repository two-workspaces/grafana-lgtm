# Grafana LGTM for Railway: the official grafana/otel-lgtm image (Grafana, Prometheus,
# Loki, Tempo, Pyroscope and an OpenTelemetry Collector in one container), with Caddy in
# front so Grafana needs a login and OTLP over the public domain needs a token.

# upgrade: skip
FROM golang:1.27.4-alpine AS trim
COPY drop-file-cache/ /src/
RUN cd /src && CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /drop-file-cache .

FROM caddy:2.11.9 AS caddy

FROM grafana/otel-lgtm:0.41.2
COPY --from=caddy /usr/bin/caddy /usr/local/bin/caddy
COPY --from=trim /drop-file-cache /usr/local/bin/drop-file-cache
COPY Caddyfile notice.Caddyfile /etc/caddy/
COPY railway-start /usr/local/bin/railway-start
# Loki keeps logs forever unless its compactor deletes them; the period comes from
# RETENTION_DAYS at start (-config.expand-env).
RUN printf '\ncompactor:\n  working_directory: /data/loki/compactor\n  retention_enabled: true\n  delete_request_store: filesystem\n\nlimits_config:\n  retention_period: ${LOKI_RETENTION_PERIOD}\n' >> /otel-lgtm/loki-config.yaml \
 && chmod 755 /usr/local/bin/railway-start
ENTRYPOINT ["/usr/local/bin/railway-start"]
CMD []
