# Servidor local de la panadería / Bakery local server

[Español](#español) · [English](#english)

## Español

En la Fase 1 el sistema corre gratis en una computadora de la panadería que
queda siempre encendida (Linux, o Windows con Docker Desktop). Las cajas de las
dos sucursales y la administración se conectan a ella por Tailscale, una red
privada gratuita que da una dirección HTTPS de confianza. Las dos sucursales
usan la misma base de datos.

**Recomendado:** conecta la computadora y el módem a un no-break (UPS). Todo
vuelve a arrancar solo después de un apagón, pero un UPS evita cortes a media
venta y daños en el disco.

### 1. Instalar
1. Instala Docker: <https://docs.docker.com/engine/install/> (en Windows,
   Docker Desktop con WSL 2).
2. Instala Tailscale en esta computadora (<https://tailscale.com/download>) e
   inicia sesión. En la consola de Tailscale (DNS) activa **MagicDNS** y
   **HTTPS Certificates**.
3. Instala Tailscale en cada caja (tableta) y en las computadoras de la otra
   sucursal, con la misma cuenta.
4. Descarga este repositorio y entra a la carpeta `deploy`.

### 2. Configurar
1. Copia `.env.example` a `.env`.
2. Llena las cuatro claves. Cada una se genera con `openssl rand -hex 32`
   (usa solo letras y números). Guarda una copia del `.env` en un lugar seguro:
   sin él no se pueden leer los respaldos con otra instalación.
3. En `BACKUP_DIR` pon la carpeta de un segundo disco o memoria USB.
4. Construye la administración web: `./build-backoffice.sh`.

### 3. Encender, apagar, actualizar
- Encender: `docker compose up -d --build`
- Publicar con HTTPS (una sola vez): `sudo tailscale serve --bg 8080`.
  Tailscale muestra la dirección, por ejemplo
  `https://panaderia.tu-red.ts.net`. Esa es la dirección del servidor para las
  cajas y la administración.
- Primer dueño (una sola vez):
  `docker compose exec server node dist/cli/create-owner.js`
- Solo en un servidor de pruebas, datos de ejemplo (productos, cuatro
  semanas de ventas, cortes, clientes, pedidos y horno):
  `docker compose exec server node dist/cli/seed-demo.js --confirm`.
  Para fotos, copia una carpeta con `concha-vainilla.jpg`, `bolillo.jpg`,
  etc. al contenedor y agrega `--photos /ruta` (o después, `--photos-only /ruta`). Se niega si ya hay ventas o
  productos, así que nunca se mezcla con datos reales.
  Si ya cargaste datos de ejemplo antes de los sabores, actualízalos sin perder
  ventas: `docker compose exec server node dist/cli/seed-demo.js --refresh-catalog`
  (una Concha con Vainilla, Chocolate y Fresa; Bebidas se ocultan; productos nuevos).
  Para que haya ventas de hoy antes de una demostración:
  `docker compose exec server node dist/cli/seed-demo.js --top-up` (agrega los días
  desde la última venta de ejemplo hasta hoy).
- Apagar: `docker compose down` (los datos se conservan).
- Actualizar: `git pull`, luego `./build-backoffice.sh` y
  `docker compose up -d --build`. Las migraciones corren solas antes del
  servidor.

### 4. Revisar que funciona
Abre `https://panaderia.tu-red.ts.net/health`. Debe decir
`"status":"ok","database":"ok"`. También `docker compose ps` debe mostrar
`server` como `healthy`.

### 5. Respaldos
- Cada noche a las `BACKUP_AT` (02:30) se guarda en `BACKUP_DIR` un respaldo
  comprimido de la base (`pos-…dump`) y otro de las fotos de productos
  (`photos-…tar.gz`, misma fecha y hora). Se borran los de más de 30 días.
- Respaldo inmediato: `docker compose exec backup sh /backup.sh now`
- Copia opcional a la nube: sincroniza `BACKUP_DIR` con Google Drive u
  OneDrive (gratis) con su aplicación de escritorio.
- **Probar un respaldo (cada semana):** `./restore-test.sh`. Restaura el más
  reciente en una base de prueba, compara los conteos, revisa que cada foto
  esté en su archivo de fotos y no toca los datos reales. Debe terminar con `OK`.
- **Restaurar de verdad** (reemplaza todos los datos):
  `./restore.sh backups/pos-AAAAMMDD-HHMM.dump` y escribe `RESTAURAR`.
  También restaura las fotos de esa misma fecha y hora.

### 6. Celulares de producción sin Tailscale (opcional)
Los celulares de los panaderos pueden entrar desde internet por una puerta
aparte que **solo deja pasar producción** (registrar el celular, NIP,
catálogo, fotos, producción, merma y horno). Administración, ventas, caja,
personal y reportes siguen solo por Tailscale, y el servidor solo acepta ahí
celulares dados de alta como «Celular de producción».
- Encender (una sola vez): `sudo tailscale funnel --bg --https=8443 http://127.0.0.1:8091`.
  Si dice que Funnel no está permitido, actívalo en el panel de Tailscale
  (Access controls → Funnel) para esta computadora.
- Revisar: `tailscale funnel status`; desde un celular sin Tailscale,
  `https://panaderia.tu-red.ts.net:8443/descargar` muestra la página de descarga.
- Apagar: `sudo tailscale funnel --https=8443 off`.

### Solo para pruebas: red local sin Tailscale
En `.env` pon `WEB_BIND=0.0.0.0` y `REQUIRE_HTTPS=false`, y abre
`http://IP-de-la-computadora:8080`. Así viaja todo sin cifrar: no lo uses con
ventas reales.

## English

In Phase 1 the system runs for free on an always-on computer at the bakery
(Linux, or Windows with Docker Desktop). The tills at both branches and the
back office reach it over Tailscale, a free private network that gives it a
trusted HTTPS name. Both branches share one database.

**Recommended:** put the computer and the router on a UPS. Everything restarts
on its own after a power cut, but a UPS avoids losing a sale midway and disk
damage.

### 1. Install
1. Install Docker: <https://docs.docker.com/engine/install/> (on Windows,
   Docker Desktop with WSL 2).
2. Install Tailscale on this computer (<https://tailscale.com/download>) and
   sign in. In the Tailscale admin console (DNS) turn on **MagicDNS** and
   **HTTPS Certificates**.
3. Install Tailscale on every till (tablet) and on the other branch's
   computers, with the same account.
4. Download this repository and open the `deploy` folder.

### 2. Configure
1. Copy `.env.example` to `.env`.
2. Fill in the four secrets, each from `openssl rand -hex 32` (letters and
   digits only). Keep a copy of `.env` somewhere safe.
3. Set `BACKUP_DIR` to a folder on a second disk or USB drive.
4. Build the back office: `./build-backoffice.sh`.

### 3. Start, stop, update
- Start: `docker compose up -d --build`
- Publish over HTTPS (once): `sudo tailscale serve --bg 8080`. Tailscale
  prints the address, e.g. `https://panaderia.your-tailnet.ts.net`; use it
  as the server address on the tills and for the back office.
- First owner (once): `docker compose exec server node dist/cli/create-owner.js`
- Test servers only, example data (products, four weeks of sales, shifts,
  customers, orders and oven tickets):
  `docker compose exec server node dist/cli/seed-demo.js --confirm`.
  For photos, copy a folder with `concha-vainilla.jpg`, `bolillo.jpg`, etc.
  into the container and add `--photos /path` (or later, `--photos-only /path`). It refuses when there are
  already sales or products, so it never mixes with real data.
  Example data loaded before flavors existed can be updated in place, keeping
  its sales: `docker compose exec server node dist/cli/seed-demo.js --refresh-catalog`
  (one Concha with Vainilla, Chocolate and Fresa; drinks hidden; newer products).
  For sales up to today before a demo:
  `docker compose exec server node dist/cli/seed-demo.js --top-up` (adds the days
  from the last example sale to today).
- Stop: `docker compose down` (data is kept).
- Update: `git pull`, then `./build-backoffice.sh` and
  `docker compose up -d --build`. Migrations run before the server starts.

### 4. Check it works
Open `https://panaderia.your-tailnet.ts.net/health`; it must show
`"status":"ok","database":"ok"`, and `docker compose ps` must show `server`
as `healthy`.

### 5. Backups
- Every night at `BACKUP_AT` (02:30) a compressed database dump (`pos-…dump`)
  and an archive of the product photos (`photos-…tar.gz`, same time stamp) go
  to `BACKUP_DIR`; files older than 30 days are deleted.
- Back up now: `docker compose exec backup sh /backup.sh now`
- Optional cloud copy: sync `BACKUP_DIR` with Google Drive or OneDrive's free
  desktop app.
- **Test a restore (weekly):** `./restore-test.sh` restores the newest dump
  into a scratch database, compares row counts, checks every photo is in its
  photo archive and leaves live data alone. It must end with `OK`.
- **Real restore** (replaces all data):
  `./restore.sh backups/pos-YYYYMMDD-HHMM.dump`, then type `RESTAURAR`. It
  restores the photos with the same time stamp too.

### 6. Production phones without Tailscale (optional)
Bakers' phones can come in from the internet through a separate door that
**only passes production** (enrolling the phone, PIN, catalog, photos,
production, waste and the oven). The back office, sales, cash, staff and
reports stay on Tailscale only, and through that door the server accepts
only devices registered as production phones.
- Turn on (once): `sudo tailscale funnel --bg --https=8443 http://127.0.0.1:8091`.
  If Funnel is not allowed, enable it for this computer in the Tailscale
  admin console (Access controls → Funnel).
- Check: `tailscale funnel status`; from a phone without Tailscale,
  `https://panaderia.your-tailnet.ts.net:8443/descargar` shows the download page.
- Turn off: `sudo tailscale funnel --https=8443 off`.

### Testing only: plain LAN without Tailscale
Set `WEB_BIND=0.0.0.0` and `REQUIRE_HTTPS=false` in `.env` and open
`http://computer-ip:8080`. Traffic is unencrypted; never use it for real sales.
