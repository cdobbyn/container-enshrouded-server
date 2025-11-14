#!/bin/bash
set -e

# Set up Proton environment
export STEAM_COMPAT_CLIENT_INSTALL_PATH="/home/enshrouded/.steam"
export STEAM_COMPAT_DATA_PATH="${WINEPREFIX}"

# Default values - Core server settings
SERVER_NAME="${SERVER_NAME:-Enshrouded Server}"
SERVER_PASSWORD="${SERVER_PASSWORD:-}"
SERVER_SLOTS="${SERVER_SLOTS:-16}"
SERVER_IP="${SERVER_IP:-0.0.0.0}"
SERVER_PORT="${SERVER_PORT:-15637}"
STEAM_PORT="${STEAM_PORT:-27015}"
SAVE_DIR="${SAVE_DIR:-/home/enshrouded/enshrouded/savegame}"

# Game settings with defaults
PLAYER_HEALTH_FACTOR="${PLAYER_HEALTH_FACTOR:-1.0}"
PLAYER_MANA_FACTOR="${PLAYER_MANA_FACTOR:-1.0}"
PLAYER_STAMINA_FACTOR="${PLAYER_STAMINA_FACTOR:-1.0}"
ENEMY_DAMAGE_FACTOR="${ENEMY_DAMAGE_FACTOR:-1.0}"
ENEMY_HEALTH_FACTOR="${ENEMY_HEALTH_FACTOR:-1.0}"
ENEMY_STAMINA_FACTOR="${ENEMY_STAMINA_FACTOR:-1.0}"
ENABLE_DURABILITY="${ENABLE_DURABILITY:-true}"
ENABLE_STARVING_DEBUFF="${ENABLE_STARVING_DEBUFF:-true}"
FOOD_BUFF_DURATION_FACTOR="${FOOD_BUFF_DURATION_FACTOR:-1.0}"

echo "Starting Enshrouded Server with Proton:"
echo "  Name: $SERVER_NAME"
echo "  Port: $SERVER_PORT"
echo "  Steam Port: $STEAM_PORT"
echo "  Max Players: $SERVER_SLOTS"
echo "  IP: $SERVER_IP"
echo "  Save Directory: $SAVE_DIR"
echo "  Proton: ${PROTON_PATH}"

# Ensure save directory exists
mkdir -p "$SAVE_DIR"

# Generate server configuration JSON
cat > "$SAVE_DIR/enshrouded_server.json" <<EOF
{
  "name": "$SERVER_NAME",
  "password": "$SERVER_PASSWORD",
  "saveDirectory": "./savegame",
  "logDirectory": "./logs",
  "ip": "$SERVER_IP",
  "gamePort": $SERVER_PORT,
  "queryPort": $STEAM_PORT,
  "slotCount": $SERVER_SLOTS,
  "gameSettings": {
    "playerHealthFactor": $PLAYER_HEALTH_FACTOR,
    "playerManaFactor": $PLAYER_MANA_FACTOR,
    "playerStaminaFactor": $PLAYER_STAMINA_FACTOR,
    "enemyDamageFactor": $ENEMY_DAMAGE_FACTOR,
    "enemyHealthFactor": $ENEMY_HEALTH_FACTOR,
    "enemyStaminaFactor": $ENEMY_STAMINA_FACTOR,
    "enableDurability": $ENABLE_DURABILITY,
    "enableStarvingDebuff": $ENABLE_STARVING_DEBUFF,
    "foodBuffDurationFactor": $FOOD_BUFF_DURATION_FACTOR
  }
}
EOF

echo "Generated server configuration:"
cat "$SAVE_DIR/enshrouded_server.json"

# Change to enshrouded directory
cd /opt/enshrouded

# Initialize Wine prefix if it doesn't exist
if [ ! -d "$WINEPREFIX" ]; then
    echo "Initializing Wine prefix..."
    mkdir -p "$WINEPREFIX"
fi

# Start the server using Proton
echo "Starting Enshrouded server..."
echo "Command: ${PROTON_PATH}/proton run enshrouded_server.exe"

# Run the server
exec "${PROTON_PATH}/proton" run ./enshrouded_server.exe
