# Demo público en Railway (todo-en-uno)

Despliega un **demo** del proyecto (Laravel + React + PostgreSQL) en Railway, aparte
del despliegue oficial de TecnoWeb. Es independiente: no toca nada de TecnoWeb.

- Frontend React y backend Laravel corren juntos en **un solo servicio** (como en local).
- La base PostgreSQL es **otro servicio** de Railway dentro del mismo proyecto.
- URL final: algo como `https://feder-demo.up.railway.app`.

Archivos que hacen esto posible (ya incluidos en el repo):
`Dockerfile`, `.dockerignore`, `railway.json`, `docker/vhost.conf`, `docker/entrypoint.sh`.

---

## 0. Requisitos

- Cuenta en https://railway.app (puedes entrar con GitHub).
- Tu repo en GitHub (Railway despliega desde ahí).
- En tu PC: `psql` instalado (ya lo usas para cargar la base en local).

---

## 1. Subir la configuración a GitHub

Desde la raíz del proyecto:

```powershell
git add Dockerfile .dockerignore railway.json docker/ docs/DESPLIEGUE_RAILWAY.md
```

```powershell
git commit -m "Demo: configuracion de despliegue en Railway"
```

```powershell
git push
```

> Nota: la carpeta `db/` está en `.gitignore`, así que las SQL **no** van al repo.
> La base se carga a mano en el paso 6 (es lo correcto: no se suben datos al repositorio).

---

## 2. Crear el proyecto en Railway

1. Railway → **New Project** → **Deploy from GitHub repo** → elige este repositorio.
2. Railway detecta el `Dockerfile` y `railway.json` solo. Aún no funcionará del todo:
   falta la base y las variables. Sigue con los pasos 3 y 4 antes de preocuparte por errores.

---

## 3. Añadir la base PostgreSQL

1. Dentro del proyecto → **New** → **Database** → **Add PostgreSQL**.
2. Quedará un servicio llamado **Postgres** junto a tu servicio web.

---

## 4. Variables de entorno del servicio web

Abre tu **servicio web** → pestaña **Variables** → pégalas (Railway permite pegar varias
con "Raw Editor"):

```
APP_NAME=FEDER
APP_ENV=production
APP_KEY=base64:6eRzD0KKfMDoMSjIy2UV5n01krzjCYcLtSL2CkthkwM=
APP_DEBUG=false
APP_TIMEZONE=America/La_Paz
APP_LOCALE=es
APP_FALLBACK_LOCALE=es
APP_FAKER_LOCALE=es_ES
LOG_CHANNEL=stack
LOG_LEVEL=error

DB_CONNECTION=pgsql
DB_URL=${{Postgres.DATABASE_URL}}

SESSION_DRIVER=file
CACHE_STORE=file
QUEUE_CONNECTION=sync
BROADCAST_CONNECTION=log
FILESYSTEM_DISK=local
MAIL_MAILER=log

FEDER_QR_SIMULADO=true
FEDER_SPA_INDEX=app/index.html
```

Detalles importantes:

- **`APP_KEY`**: puedes dejar la de arriba (sirve para el demo) o generar una propia con
  `php artisan key:generate --show` en tu backend y pegarla.
- **`DB_URL=${{Postgres.DATABASE_URL}}`**: es una *referencia* a la base. Si tu servicio de
  base no se llama exactamente `Postgres`, cambia ese nombre por el real.
- `APP_URL` no es obligatorio (el frontend llama a la API con rutas relativas). Si quieres,
  tras el paso 5 añádelo con tu dominio, p. ej. `APP_URL=https://feder-demo.up.railway.app`.

---

## 5. Desplegar y obtener la URL

1. Railway recompila al guardar las variables (o pulsa **Deploy**).
2. En el servicio web → **Settings** → **Networking** → **Generate Domain**.
3. Al abrir el dominio verás el frontend. El catálogo y el login seguirán vacíos
   **hasta cargar la base** (paso 6).

Para ver que el backend vive: abre `https://TU-DOMINIO/api/ping`.

---

## 6. Cargar el esquema y los datos (desde tu PC)

Railway da una URL **pública** de la base: servicio **Postgres** → pestaña **Variables**
→ copia `DATABASE_PUBLIC_URL` (termina en `...proxy.rlwy.net:PUERTO`).

Desde la raíz del proyecto (donde está `db/`), carga en orden:

```powershell
psql "PEGA_AQUI_DATABASE_PUBLIC_URL" -v ON_ERROR_STOP=1 -f db/01_schema.sql -f db/02_datos_dominio.sql -f db/03_datos_web.sql
```

(Son las mismas tres SQL de la entrega.)

---

## 7. Contraseñas del demo

Si no puedes iniciar sesión con las cuentas de ejemplo, fija contraseñas conocidas.
Con la **Railway CLI** (`npm i -g @railway/cli`, luego `railway link` al proyecto):

```powershell
railway ssh
```

Ya dentro del contenedor:

```sh
cd /var/www/html/backend && php artisan feder:restablecer-contrasenas --solo-demostracion --confirmar --mostrar
```

Copia las contraseñas que imprime (se muestran una sola vez).

---

## Limitaciones de este demo (no afectan a TecnoWeb)

- **Almacenamiento efímero**: en cada redepliegue se reinician sesiones, caché, logs y las
  imágenes *subidas* (`public/imagenes/gestionadas/`). Las imágenes del catálogo incluidas
  en el repo sí persisten. Para un demo es aceptable; si necesitaras persistencia, se añade
  un *volume* de Railway montado en `storage/` e `imagenes/gestionadas/`.
- QR de pago en modo simulado (`FEDER_QR_SIMULADO=true`), igual que en la demostración.
