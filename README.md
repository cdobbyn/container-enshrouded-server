# Enshrouded Server Container

A Kubernetes-native Enshrouded dedicated server container built for single-process operation using Podman and Proton. This implementation separates concerns by running only the Enshrouded server process in a container-optimized environment.

## Architecture

This setup uses a multi-stage build approach:

1. **enshrouded-installer**: Downloads Enshrouded server via SteamCMD
2. **enshrouded-server**: Runtime with Proton for Windows binary compatibility

## Features

- **Single Process**: Runs only the Enshrouded server (no supervisor/cron)
- **Kubernetes Native**: Designed for container orchestration
- **Proton Support**: Uses GloriousEggroll Proton for Windows compatibility
- **Version Tagging**: Automatically tags images with Enshrouded build IDs
- **Security**: Runs as non-root user (enshrouded:1000)
- **Health Checks**: Built-in container health monitoring

## Building

### Prerequisites

- Podman installed
- Internet connection (for downloading steamcmd, Proton, and Enshrouded server)

### Build Process

```bash
# Build the server image
make build

# Build with specific Proton version
make build PROTON_VERSION=9.0-3

# Build with specific Enshrouded version
make build BUILDID=12345678
```

The build script will:
1. Query steamcmd for the current Enshrouded server build ID
2. Download and install Proton runtime
3. Build the Enshrouded server image with both `latest` and version-specific tags

### Manual Build

```bash
# Build Enshrouded server
podman build -t localhost/enshrouded-server:latest -f Containerfile .
```

## Running

### Basic Usage

```bash
podman run -d --name enshrouded-server \
  -p 15636-15637:15636-15637/udp \
  -p 15636-15637:15636-15637/tcp \
  -p 27015:27015/udp \
  -v enshrouded-saves:/home/enshrouded/enshrouded/savegame \
  -e SERVER_NAME="My Enshrouded Server" \
  -e SERVER_PASSWORD="mypassword" \
  -e SERVER_SLOTS=16 \
  localhost/enshrouded-server:latest
```

### Environment Variables

#### Core Server Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `SERVER_NAME` | "Enshrouded Server" | Display name of the server |
| `SERVER_PASSWORD` | "" | Password for the server (empty = no password) |
| `SERVER_SLOTS` | 16 | Maximum number of players |
| `SERVER_IP` | "0.0.0.0" | Server bind IP address |
| `SERVER_PORT` | 15637 | Primary game port |
| `STEAM_PORT` | 27015 | Steam query port |
| `SAVE_DIR` | "/home/enshrouded/enshrouded/savegame" | Save game directory |

#### Game Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `PLAYER_HEALTH_FACTOR` | 1.0 | Player health multiplier |
| `PLAYER_MANA_FACTOR` | 1.0 | Player mana multiplier |
| `PLAYER_STAMINA_FACTOR` | 1.0 | Player stamina multiplier |
| `ENEMY_DAMAGE_FACTOR` | 1.0 | Enemy damage multiplier |
| `ENEMY_HEALTH_FACTOR` | 1.0 | Enemy health multiplier |
| `ENEMY_STAMINA_FACTOR` | 1.0 | Enemy stamina multiplier |
| `ENABLE_DURABILITY` | true | Enable item durability |
| `ENABLE_STARVING_DEBUFF` | true | Enable hunger mechanics |
| `FOOD_BUFF_DURATION_FACTOR` | 1.0 | Food buff duration multiplier |

#### System Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `PUID` | 1000 | User ID for file permissions |
| `PGID` | 1000 | Group ID for file permissions |
| `PROTON_PATH` | /opt/proton/proton | Path to Proton installation |
| `WINEPREFIX` | /home/enshrouded/.wine | Wine prefix directory |
| `WINEARCH` | win64 | Wine architecture |

### Advanced Configuration

```bash
podman run -d --name enshrouded-server \
  -p 15636-15637:15636-15637/udp \
  -p 15636-15637:15636-15637/tcp \
  -p 27015:27015/udp \
  -v enshrouded-saves:/home/enshrouded/enshrouded/savegame \
  -e SERVER_NAME="Dobbo's Enshrouded" \
  -e SERVER_PASSWORD="supersecret" \
  -e SERVER_SLOTS=8 \
  -e PLAYER_HEALTH_FACTOR=1.5 \
  -e ENEMY_DAMAGE_FACTOR=0.8 \
  -e ENABLE_DURABILITY=false \
  --memory=4g \
  --cpus=2 \
  localhost/enshrouded-server:latest
```

## Kubernetes Deployment

Example Kubernetes manifests:

### Deployment

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: enshrouded-server
spec:
  replicas: 1
  selector:
    matchLabels:
      app: enshrouded-server
  template:
    metadata:
      labels:
        app: enshrouded-server
    spec:
      containers:
      - name: enshrouded-server
        image: localhost/enshrouded-server:latest
        ports:
        - containerPort: 15636
          protocol: UDP
        - containerPort: 15636
          protocol: TCP
        - containerPort: 15637
          protocol: UDP
        - containerPort: 15637
          protocol: TCP
        - containerPort: 27015
          protocol: UDP
        env:
        - name: SERVER_NAME
          value: "Kubernetes Enshrouded"
        - name: SERVER_PASSWORD
          valueFrom:
            secretKeyRef:
              name: enshrouded-secret
              key: password
        - name: SERVER_SLOTS
          value: "16"
        volumeMounts:
        - name: saves
          mountPath: /home/enshrouded/enshrouded/savegame
        resources:
          requests:
            memory: "2Gi"
            cpu: "1"
          limits:
            memory: "4Gi"
            cpu: "2"
      volumes:
      - name: saves
        persistentVolumeClaim:
          claimName: enshrouded-saves
```

### Service (with MetalLB LoadBalancer)

```yaml
apiVersion: v1
kind: Service
metadata:
  name: enshrouded-server
spec:
  type: LoadBalancer
  selector:
    app: enshrouded-server
  ports:
  - name: game-port-1-udp
    port: 15636
    targetPort: 15636
    protocol: UDP
  - name: game-port-1-tcp
    port: 15636
    targetPort: 15636
    protocol: TCP
  - name: game-port-2-udp
    port: 15637
    targetPort: 15637
    protocol: UDP
  - name: game-port-2-tcp
    port: 15637
    targetPort: 15637
    protocol: TCP
  - name: steam-query
    port: 27015
    targetPort: 27015
    protocol: UDP
```

## Volumes

- `/home/enshrouded/enshrouded/savegame`: World saves, configuration files, and player data
- `/opt/enshrouded/logs`: Server log files (optional)

## Ports

- `15636/udp` and `15636/tcp`: Primary game port
- `15637/udp` and `15637/tcp`: Secondary game port
- `27015/udp`: Steam query port for server discovery

## Using Proton

This container uses [GloriousEggroll's Proton-GE](https://github.com/GloriousEggroll/proton-ge-custom) to run the Windows Enshrouded server binary on Linux. Proton provides better compatibility than Wine for gaming applications.

### Benefits of Proton
- Better game compatibility than vanilla Wine
- Optimized for gaming workloads
- Active development and community support
- Regular updates for new games

## Logging

The server logs to stdout/stderr by default, making it compatible with standard container logging solutions:

- `podman logs enshrouded-server`
- Kubernetes logging drivers
- External log aggregation (ELK, Loki, etc.)

## Health Checks

The container includes a built-in health check that verifies the Enshrouded server process is running:

```bash
# Check container health
podman inspect enshrouded-server --format='{{.State.Health.Status}}'
```

## Troubleshooting

### Server Won't Start
1. Check logs: `podman logs enshrouded-server`
2. Verify port availability: `ss -ulnp | grep -E '1563[6-7]|27015'`
3. Check memory allocation (Enshrouded needs ~2GB minimum)
4. Verify Proton downloaded correctly: `podman exec enshrouded-server ls -la /opt/proton/`

### Can't Connect to Server
1. Verify ports are exposed and accessible
2. Check firewall rules for UDP/TCP on ports 15636-15637 and 27015
3. Verify password matches if set
4. Check server logs for "HostOnline" status

### Performance Issues
1. Increase memory allocation (`--memory=4g`)
2. Increase CPU allocation (`--cpus=2`)
3. Monitor resource usage: `podman stats enshrouded-server`
4. Consider adjusting game settings (enemy health, etc.)

### Proton Issues
1. Verify Proton version is compatible: Try different `PROTON_VERSION` build arg
2. Check Wine prefix initialization: `podman exec enshrouded-server ls -la $WINEPREFIX`
3. Review Proton logs in container output

## Development

### Quick Development Loop

```bash
# Build and run in one command
make dev

# View logs
make logs

# Stop server
make stop
```

### Makefile Targets

- `make build` - Build container image
- `make run` - Run test container
- `make logs` - Show container logs
- `make stop` - Stop and remove test container
- `make clean` - Remove images
- `make dev` - Build and run for development
- `make help` - Show all available targets

## Security Considerations

- Container runs as non-root user (enshrouded:1000)
- Minimal runtime dependencies
- Single process reduces attack surface
- Use secrets for passwords in production environments
- Regular updates via automatic build ID detection

## License

MIT License

