# Arma 3 Life — Docker

Dedicated **Arma 3** server (Life mode) ready to run with Docker, built on a native Debian image. The image installs SteamCMD, downloads the Arma 3 server automatically, and keeps the container alive so you can start and stop the server whenever you want with `docker exec`. It includes an integrated **MariaDB** service for extDB3.

---

## Requirements

- **Docker** and **Docker Compose** installed.
- A **Steam account** with Steam Guard. It does not need to own Arma 3 to download the dedicated server. Using a secondary account is recommended.
- On **Linux**, your host user must have **UID 1000** (check it with `id -u`). This is what lets you edit the volume files without permission issues. On **Windows** this doesn't apply, you can ignore it.

---

## Project structure

```
arma3-life-docker/
├── docker-compose.yml
├── .env                       ← you create this (do NOT commit it)
├── .env.example               ← variables template
├── mariadb/                   ← database data (created automatically)
└── files/
    ├── Dockerfile
    ├── entrypoint.sh
    ├── start                  ← copied to /usr/local/bin in the image
    ├── stop                   ← copied to /usr/local/bin in the image
    ├── arma3/                 ← the server is installed here
    │   ├── automatic_restart.sh   ← renamed from the _example file
    │   ├── server.cfg
    │   ├── @extDB3/           ← mod (with its extdb3-conf.ini inside)
    │   ├── @life_server/      ← mod
    │   ├── extdb3-conf_example.ini  ← DB connection template
    │   └── beserver_x64_example.cfg ← BattlEye (RCon) template
    ├── configs/
    ├── mpmissions/            ← your mission goes here (e.g. HydraLife.Altis)
    ├── steam/                 ← cached Steam session
    └── steam-share/
```

---

## Setup

**1. Create the volume folders** before starting anything, so they are owned by your UID and not by root:

```bash
mkdir -p files/arma3 files/configs files/mpmissions files/steam files/steam-share mariadb
```

**2. Create your `.env` file** from the template and fill in your data:

```bash
cp .env.example .env
```

Variables you need to fill in the `.env`:

```
STEAM_USER=your_steam_user
STEAM_PASS=your_steam_password
DB_ROOT_PASSWORD=a_root_password
DB_NAME=altislife
DB_USER=your_db_user
DB_PASSWORD=your_db_password
```

---

## First boot (important — read this)

The **first time**, you must log in to Steam interactively to enter the Steam Guard code. If you run `docker compose up -d` directly without doing this, SteamCMD won't be able to ask you for the code, it will fail, and the container won't start.

Run SteamCMD once interactively so it caches the session:

```bash
docker compose run --rm --entrypoint /home/steam/steamcmd/steamcmd.sh arma3 \
  +force_install_dir /home/steam/arma3 +login YOUR_USER +quit
```

It will ask for your password and the **Steam Guard code** sent to your phone. Once done, the session is saved in `files/steam`, which is a persistent volume, so **subsequent boots will no longer ask for your phone**.

If the session ever expires (password change, long inactivity), just repeat this step once.

---

## Daily usage

**Bring up the container** (installs/updates the server if needed and leaves it ready, with Arma **stopped**):

```bash
docker compose up -d
```

**Start the Arma server:**

```bash
docker exec arma3 start
```

**Stop the Arma server** (without taking down the container):

```bash
docker exec arma3 stop
```

The container stays alive even when the Arma server is stopped, thanks to a guardian process. That's why you can start and stop the server as many times as you want with `docker exec`.

> Before running `docker compose down`, stop the server with `docker exec arma3 stop` so it shuts down cleanly.

---

## Configuration

### Mission launch script

Rename the example file and adjust it to your setup:

```bash
mv files/arma3/automatic_restart_example.sh files/arma3/automatic_restart.sh
chmod +x files/arma3/automatic_restart.sh
```

Inside is the `arma3server_x64` launch line, where you define the mission, mods, and server parameters.

### Mods (extDB3 + life_server)

- Place the mods inside `files/arma3/`, with names **exactly matching** those in `automatic_restart.sh` (`@extDB3`, `@life_server`): Linux is case-sensitive.
- Copy each mod's `.bikey` files into the `keys/` folder.
- Place your mission in `files/mpmissions/` (for example `HydraLife.Altis`).

### Connecting extDB3 to the database

Copy the template into the mod and fill in your details:

```bash
cp files/arma3/extdb3-conf_example.ini files/arma3/@extDB3/extdb3-conf.ini
```

In `extdb3-conf.ini`, the IP is **not** `127.0.0.1`, but the name of the database service:

```ini
IP = mariadb
Port = 3306
Username = your_db_user
Password = your_db_password
Database = altislife
```

Since Arma and MariaDB are in the same `docker-compose.yml`, they see each other by name. The username, password, and database must match those in the `.env`.

### BattlEye and RCon (optional)

Once the server has been downloaded, copy the template and set `RConPassword` to a long password without spaces:

```bash
cp files/arma3/beserver_x64_example.cfg files/arma3/battleye/beserver_x64.cfg
```

Then set `BattlEye = 1;` in `server.cfg`. In the template, RCon listens on port 2305/UDP, which `docker-compose.yml` already publishes.

> BattlEye generates `beserver_x64_active_*.cfg` copies. If you change the configuration and it is not applied, stop the server and delete those copies.

### Difficulty (third person, tags, etc.)

Custom difficulty is **not configured in `server.cfg`**, but in the `.Arma3Profile` file. To edit it:

1. Start the server once so the profile file is generated.
2. **Stop the server** (`docker exec arma3 stop`) — if you edit it while the server is running, it will overwrite your changes when it closes.
3. Edit the `.Arma3Profile` inside your profiles folder (under `files/arma3/profiles/`) and add your `class DifficultyPresets` block.
4. Start it again.

In `server.cfg` you only **select** the preset (`forcedDifficulty = "Custom";`), but its content lives in the `.Arma3Profile`.

---

## Updating Arma 3

The server installs itself on the first boot and won't download again as long as the binary exists. When a new version comes out and you need to update, do it manually:

```bash
docker exec arma3 stop
docker exec arma3 /home/steam/steamcmd/steamcmd.sh \
  +force_install_dir /home/steam/arma3 +login YOUR_USER +app_update 233780 +quit
docker exec arma3 start
```

---

## Automatic restarts (optional)

You can schedule restarts with **cron on the host** calling your scripts. For example, a `restart.sh` script:

```bash
docker exec arma3 stop
sleep 20
docker exec arma3 start
```

And a crontab entry (`crontab -e`) to restart every day at 6:00:

```
0 6 * * * /path/to/restart.sh
```

---

## Security

- **Never commit the `.env` file.** It contains your Steam and database credentials. Make sure it's in `.gitignore`.
- The same applies to `extdb3-conf.ini` (it holds the DB password) and the data folders (`files/steam`, `files/arma3`, `mariadb`).
- Before opening the server to players, change the example passwords in `server.cfg` and set `verifySignatures = 2`.

---

## Notes

- The server ports are **UDP** (2302–2306).
- The Arma server runs as the `steam` user (UID 1000) inside the container.
- Each boot's logs are archived with a timestamp in `files/arma3/logs/`.

---

<p align="center">Made by <a href="https://github.com/MDEMARIANO">MDEMARIANO</a></p>