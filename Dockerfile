
FROM debian:bookworm-slim

# Install only the application dependencies
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        bash \
        fortune-mod \
        fortunes-min \
        cowsay \
        netcat-openbsd \
        ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Debian installs cowsay and fortune in /usr/games
ENV PATH="/usr/games:${PATH}"

# Create a dedicated non-root user
RUN useradd --system --uid 10001 \
    --create-home \
    --shell /usr/sbin/nologin wisecow

# Create application directory and grant ownership
WORKDIR /app
RUN chown wisecow:wisecow /app

# Copy application script
COPY --chown=wisecow:wisecow wisecow.sh /app/wisecow.sh

# Run as non-root
USER 10001

# Application port
EXPOSE 4499

# Start the application
CMD ["bash", "/app/wisecow.sh"]

