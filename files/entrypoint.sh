#!/bin/bash

set -e

if [ ! -f /home/steam/arma3/arma3server_x64 ]; then
    echo "Servidor no instalado, descargando..."
    /home/steam/steamcmd/steamcmd.sh +force_install_dir /home/steam/arma3 +login "$STEAM_USER" "$STEAM_PASS" +app_update 233780 +quit
else
    echo "Servidor ya instalado, saltando descarga."
fi

mkdir -p ~/.steam/sdk64/
ln -sf ~/steamcmd/linux64/steamclient.so ~/.steam/sdk64/steamclient.so

exec sleep infinity;