FROM invoiceninja/invoiceninja-debian:5

USER root

# Install nginx alongside the existing php-fpm so the container can serve
# HTTP traffic on a single port (Railway's $PORT) without a sidecar service.
RUN apt-get update \
    && apt-get install -y --no-install-recommends nginx gettext-base \
    && rm -rf /var/lib/apt/lists/* \
    && rm -f /etc/nginx/sites-enabled/default

# Replace nginx default site with the Laravel + Invoice Ninja config.
# Server-scoped directives only — Debian's default nginx.conf already sets
# http-level gzip / server_tokens, so duplicating them here crashes nginx.
COPY nginx/laravel.conf.template /etc/nginx/templates/laravel.conf.template

# Custom supervisord config bundles nginx with the existing
# php-fpm + queue-worker + scheduler programs.
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# Render PORT into nginx config and chain to upstream init.sh.
COPY entrypoint.sh /usr/local/bin/railway-entrypoint.sh
RUN chmod +x /usr/local/bin/railway-entrypoint.sh

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=3 \
    CMD curl -fsS "http://127.0.0.1:${PORT:-8080}/health" || exit 1

ENTRYPOINT ["/usr/local/bin/railway-entrypoint.sh"]
CMD ["supervisord", "-c", "/etc/supervisor/supervisord.conf"]
