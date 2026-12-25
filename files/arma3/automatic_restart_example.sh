#!/bin/bash

DIRECTORIO_A3SERVER=/home/steam/arma3

if [ ! -d "$DIRECTORIO_A3SERVER/logs" ]; then 
	echo "Creando directorio de logs."
	mkdir "$DIRECTORIO_A3SERVER/logs"
	echo "Directorio creado."
else
	echo "El directorio existe."
fi

echo "Arreglando log"
TIMESTAMP=`date +%s`
if [ -f "$DIRECTORIO_A3SERVER/log.rpt" ]; then
	mv "$DIRECTORIO_A3SERVER/log.rpt" "$DIRECTORIO_A3SERVER/logs/$TIMESTAMP.rpt"
	echo "Log arreglado y añadido a la carpeta $DIRECTORIO_A3SERVER/logs"
fi

echo "Iniciando servidor de Arma 3"
cd $DIRECTORIO_A3SERVER
./arma3server_x64 -name=server -bepath=battleye -profiles=profiles -config=server.cfg -mod="@extDB3;@life_server" -servermod="@extDB3" -autoinit >> log.rpt 2>&1 &

echo $! > /tmp/arma.pid