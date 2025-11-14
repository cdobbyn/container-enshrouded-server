# Multi-stage Containerfile for Enshrouded Server with Proton
# Stage 1: Download and install Enshrouded server using steamcmd
FROM steamcmd/steamcmd:latest AS enshrouded-installer

# Build arguments for specific version downloads
ARG ENSHROUDED_BUILDID=""
ARG ENSHROUDED_APPID="2278520"

# Install Enshrouded server via steamcmd
# If ENSHROUDED_BUILDID is provided, download specific version
# Otherwise, use app_update for latest version
RUN if [ -n "$ENSHROUDED_BUILDID" ]; then \
        echo "Downloading specific build ID: $ENSHROUDED_BUILDID"; \
        steamcmd +@sSteamCmdForcePlatformType windows \
            +login anonymous \
            +download_depot $ENSHROUDED_APPID $ENSHROUDED_BUILDID \
            +quit && \
        mkdir -p /opt/enshrouded && \
        cp -r /root/.steam/steam/steamapps/content/app_$ENSHROUDED_APPID/* /opt/enshrouded/; \
    else \
        echo "Downloading latest version"; \
        steamcmd +@sSteamCmdForcePlatformType windows \
            +login anonymous \
            +force_install_dir /opt/enshrouded \
            +app_update $ENSHROUDED_APPID validate \
            +quit; \
    fi

# Stage 2: Runtime with Proton
FROM ghcr.io/cdobbyn/debian:latest

# Install Proton dependencies
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        wget \
        xz-utils \
        python3 \
        python3-pip \
    && rm -rf /var/lib/apt/lists/*

# Download and install Proton
ARG PROTON_VERSION="9.0-4"
RUN mkdir -p /opt/proton && \
    cd /opt/proton && \
    wget -q https://github.com/GloriousEggroll/proton-ge-custom/releases/download/GE-Proton${PROTON_VERSION}/GE-Proton${PROTON_VERSION}.tar.gz && \
    tar -xzf GE-Proton${PROTON_VERSION}.tar.gz && \
    rm GE-Proton${PROTON_VERSION}.tar.gz && \
    mv GE-Proton${PROTON_VERSION} proton

# Copy Enshrouded server files from installer stage
COPY --from=enshrouded-installer --chown=enshrouded:enshrouded /opt/enshrouded /opt/enshrouded

# Create necessary directories
RUN mkdir -p /home/enshrouded/.steam /home/enshrouded/enshrouded/savegame /opt/enshrouded/logs \
    && chown -R enshrouded:enshrouded /home/enshrouded /opt/enshrouded

# Copy entrypoint script
COPY --chown=enshrouded:enshrouded enshrouded-start.sh /opt/enshrouded/enshrouded-start.sh
RUN chmod +x /opt/enshrouded/enshrouded-start.sh

# Environment variables for Enshrouded server
ENV SERVER_NAME="Enshrouded Server" \
    SERVER_PASSWORD="" \
    SERVER_SLOTS=16 \
    SERVER_IP="0.0.0.0" \
    SERVER_PORT=15637 \
    STEAM_PORT=27015 \
    PUID=1000 \
    PGID=1000 \
    USER=enshrouded \
    PROTON_PATH=/opt/proton/proton \
    WINEPREFIX=/home/enshrouded/.wine \
    WINEARCH=win64

# Switch to enshrouded user
USER enshrouded
WORKDIR /opt/enshrouded

# Expose Enshrouded ports
# 15636-15637: Game ports (UDP/TCP)
# 27015: Steam query port (UDP)
EXPOSE 15636/udp 15636/tcp
EXPOSE 15637/udp 15637/tcp
EXPOSE 27015/udp

# Health check - look for server process
HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=3 \
    CMD pgrep -f "enshrouded_server.exe" || exit 1

# Use custom entrypoint script
ENTRYPOINT ["/opt/enshrouded/enshrouded-start.sh"]
