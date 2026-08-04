FROM debian:bookworm-slim

# Instalamos dependencias y ultimas actualizaciones.
RUN dpkg --add-architecture i386
RUN apt-get update && apt install curl libtbbmalloc2 libtbb2:i386 net-tools tar vim ca-certificates lib32gcc-s1 -y

# Generamos el usuario steam y su home.
RUN useradd -m steam

# Generamos los script para iniciar y apagar el servidor desde fuera del docker.
COPY --chown=steam:steam start /usr/local/bin/
RUN chmod +x /usr/local/bin/start
COPY --chown=steam:steam stop /usr/local/bin/
RUN chmod +x /usr/local/bin/stop

# Cambiamos al usuario steam y asignamos como WORKDIR su home.
USER steam
WORKDIR /home/steam

#Instalamos steamcmd y el script "entrypoint" para hacer nuestras configuraciones.
RUN mkdir steamcmd; cd steamcmd; curl -sqL "https://client-update.steamstatic.com/installer/steamcmd_linux.tar.gz" | tar zxvf -; cd /home/steam
COPY --chown=steam:steam entrypoint.sh /home/steam/
RUN chmod +x /home/steam/entrypoint.sh

# Exposeamos los puertos y arrancamos el script.
EXPOSE 2302-2306/udp
ENTRYPOINT [ "/home/steam/entrypoint.sh" ]