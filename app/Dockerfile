# Build stage: inject the source revision into the HTML page
FROM alpine:3.22 AS builder

ARG BUILD_SHA=local

WORKDIR /build

COPY index.html .

RUN sed "s/BUILD_ID_PLACEHOLDER/${BUILD_SHA}/g" index.html > /build/index.generated.html \
    && mv /build/index.generated.html /build/index.html

# Runtime stage: serve the application using NGINX
FROM nginx:1.28.3-alpine-slim

ARG BUILD_SHA=local

LABEL org.opencontainers.image.title="DevOps Intern Final Assessment"
LABEL org.opencontainers.image.version="1.0.0"
LABEL org.opencontainers.image.revision="${BUILD_SHA}"

# Remove the default NGINX configuration
RUN rm /etc/nginx/conf.d/default.conf

# Copy custom NGINX configuration
COPY nginx.conf /etc/nginx/nginx.conf

# Copy the built application
COPY --from=builder /build/index.html /usr/share/nginx/html/index.html

# Prepare writable directories and configure non-root execution
RUN mkdir -p /tmp/client_temp /tmp/proxy_temp \
    /tmp/fastcgi_temp /tmp/uwsgi_temp /tmp/scgi_temp \
    && chown -R 101:101 /usr/share/nginx/html /var/cache/nginx /tmp \
    && chmod -R 755 /usr/share/nginx/html \
    && chmod -R 700 /var/cache/nginx /tmp

USER 101:101

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1

CMD ["nginx", "-g", "daemon off;"]
