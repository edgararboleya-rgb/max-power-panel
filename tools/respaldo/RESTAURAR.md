# Restaurar

> **Si se pierde la contraseña de restic (`RESTIC_CLAVE`), las copias no las puede
> leer nadie.** Ni Backblaze, ni GitHub, ni Claude. GitHub la tiene guardada pero no
> la enseña. Mientras los trabajos sigan corriendo y la app siga viva, se arregla
> empezando un almacén nuevo con otra contraseña: parte E, pasos 4 y 6, pero corriendo el 1
> con "primera vez" marcado. Si se pierde la contraseña **y** la app, no hay remedio.

¿Qué pasó?

- Quiero ver qué copias hay → **A**
- Toca el ensayo del mes → **B**
- Se perdió la app o el proyecto de Supabase → **C**
- Solo necesito un archivo, o unos datos → **D**
- Alguien borró las copias, o llegó una `ALERTA` → **E**
- Creo que robaron una llave → **F**
- Un trabajo salió en rojo → **G**

---

## A. Ver qué copias hay

Repositorio privado → **Actions** → **6 Ver las copias guardadas** → **Run workflow**.
Al abrirlo sale la lista: número, tipo y fecha (hora UTC).

```
1a2b3c4d  base  2027-01-31 12:23 UTC
```

## B. El ensayo de cada mes (unos 30 minutos)

La prueba del domingo monta la copia en un Postgres cualquiera. Este ensayo la monta en
un Supabase de verdad, que es lo que harías el día malo.

**1. Un proyecto nuevo y vacío.** En Supabase: **New project**, nombre `ensayo`, misma
región. Guarda la contraseña de la base que pongas. Espera a que esté listo. **Nunca**
uses un proyecto que tenga algo dentro (el trabajo se niega si ve tablas).

- En **Storage** → ajustes, sube el límite de tamaño por archivo si tienes archivos
  grandes. En el plan gratis el límite es bajo: si no caben, el trabajo falla en
  "subiendo los archivos", aunque la base haya vuelto bien.

**2. Siete secretos** en el repositorio privado (**Settings** → **Secrets and
variables** → **Actions**), con los datos del proyecto **ensayo**, sacados igual que en
`PASOS-EDGAR.md`, parte 5:

- `DESTINO_SERVIDOR` — Connect → Session pooler → *host*
- `DESTINO_USUARIO` — el *user* tal cual, `postgres.` y unas letras (aquí **no** se
  cambia por `respaldo`)
- `DESTINO_CLAVE` — la contraseña de la base que acabas de poner
- `DESTINO_S3_PUNTO`, `DESTINO_S3_REGION`, `DESTINO_S3_LLAVE_ID`,
  `DESTINO_S3_LLAVE_SECRETA` — Storage → S3 → New access key

**3. Correrlo.** **Actions** → **5 Restaurar todo en un proyecto nuevo** → **Run
workflow** → escribe `RESTAURAR` → **Run workflow**. Los otros dos espacios van vacíos
(usa las últimas copias).

Bien se ve así:

```
base restaurada IGUAL: 120 tablas, 45000 filas
archivos restaurados e iguales byte a byte: 900
  fn_verificar_cadena():
    ...: bien
TERMINO BIEN
```

**4. Mirar con tus ojos.** En el proyecto **ensayo**, **SQL Editor**:

```sql
select * from fn_verificar_cadena();
```

La columna `ok` debe decir `true` en todas las filas. Después abre **Storage** y abre un
plano, un recibo y una foto.

**5. Recoger.** Borra el proyecto **ensayo** (**Settings** → **General** → **Delete
project**; lee dos veces el nombre). Borra los siete secretos `DESTINO_`. Anota la fecha.

No enciendas los trabajos programados ni pongas claves del Vault en el ensayo:
empezaría a llamar a los servicios de verdad.

## C. El día malo: levantar la app otra vez

1. Haz la parte B, pasos 1 a 4, con un proyecto en tu **plan de pago**, nombre definitivo.
   Si lo de hoy ya estaba dañado cuando se copió, elige una copia anterior: mira el número
   en la parte A y ponlo en "Numero de la copia de la base".
2. **Vault.** En SQL Editor, una por cada clave (los nombres están en
   `vault-nombres.txt`, parte D):

   ```sql
   select vault.create_secret('VALOR', 'NOMBRE');
   ```

3. **Trabajos programados.** Están en `cron.sql` (parte D). **Ojo:** muchos llevan dentro
   la dirección del proyecto viejo. Cambia esa dirección por la nueva y pégalos en el SQL
   Editor. Los que dicen `(apagado)` déjalos apagados.
4. **Funciones (Edge Functions)** y sus secretos: se publican de nuevo desde el
   repositorio de la app. Pídeselo a Claude.
5. **La app:** cambia la dirección del proyecto y la llave pública. Todos tendrán que
   entrar otra vez, con su contraseña de siempre.
6. **Ajustes del panel:** correo, direcciones permitidas, proveedores de entrada.
7. **Roles propios** que entren con contraseña: hay que ponerles una nueva.
8. **El respaldo mismo:** haz de nuevo la parte 5 de `PASOS-EDGAR.md` y cambia los
   secretos `BD_` y `S3_`. Corre el 1, el 2 y el 4.
9. Borra los secretos `DESTINO_`.

## D. Sacar un solo archivo o unos datos

1. Repositorio privado → **Code** → **Codespaces** → **Create codespace on main**.
2. En la terminal, una línea a la vez:

   ```
   scripts/instalar.sh
   scripts/bajar-copia.sh archivos
   ```

   (o `scripts/bajar-copia.sh base`). Para una copia que no sea la última, agrega su
   número: `scripts/bajar-copia.sh archivos 1a2b3c4d`.
3. Pide cinco valores, que tienes en tu gestor de contraseñas. No se ven al pegarlos.
4. Los archivos quedan en `~/copia-archivos/buckets/`, en las mismas carpetas que en
   Storage. Para verlos: `code ~/copia-archivos`, y clic derecho → **Download**.
   La copia de la base queda en `~/copia-base/`: ahí están `cron.sql` y
   `vault-nombres.txt`.
5. **Al terminar borra el codespace** (github.com/codespaces → tres puntos → **Delete**):
   ahí quedaron datos reales sin cifrar.

Para recuperar **unas filas** de la base, lo más seguro es el ensayo (parte B) y copiar
las filas desde ahí. No pegues `datos.sql` en el proyecto vivo.

## E. Si alguien borró las copias

Se nota porque el respaldo dice `no hay almacen de copias`, o la limpieza dice `ALERTA`.
Las copias no están perdidas: están escondidas **45 días**. No corras "primera vez".

1. **Cierra la puerta.** En Backblaze → **Application Keys**, borra la llave
   `respaldo-sin-borrar`. Cambia la contraseña de GitHub y de Backblaze.
   **No borres el bucket ni toques sus reglas.**
2. Averigua **cuándo** fue: la hora del último trabajo que salió bien (**Actions**).
3. Abre un codespace (parte D, paso 1) y corre `scripts/instalar.sh`. Hace falta una llave
   que pueda leer: en Backblaze → **Add a New Application Key**, solo ese bucket, tipo
   **Read Only**. Luego, con la hora del paso 2 en este formato (hora UTC):

   ```
   read -rsp "B2_PUNTO: " B2_PUNTO; echo; read -rsp "B2_BUCKET: " B2_BUCKET; echo
   read -rsp "ID de la llave de leer: " B2_LLAVE_ID; echo; read -rsp "Clave de la llave de leer: " B2_LLAVE_SECRETA; echo
   read -rsp "RESTIC_CLAVE: " RESTIC_CLAVE; echo
   export B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA RESTIC_CLAVE
   scripts/rescatar-escondidos.sh 2027-01-31T12:00:00Z ~/rescatado
   ```

   Bien: `almacen rescatado y entero en ...`. Si dice que no está entero, prueba con una
   hora algo anterior. Si no cabe en el codespace, hazlo en una computadora.
4. **Un almacén nuevo.** Genera otra llave maestra y corre `scripts/crear-bucket-b2.sh`
   (parte 4 de `PASOS-EDGAR.md`). Guarda los cuatro valores nuevos.
5. **Sube lo rescatado** al nuevo:

   ```
   read -rsp "B2_PUNTO nuevo: " p; echo; read -rsp "B2_BUCKET nuevo: " b; echo
   read -rsp "B2_LLAVE_ID nueva: " RCLONE_S3_ACCESS_KEY_ID; echo; read -rsp "B2_LLAVE_SECRETA nueva: " RCLONE_S3_SECRET_ACCESS_KEY; echo
   export RCLONE_S3_ACCESS_KEY_ID RCLONE_S3_SECRET_ACCESS_KEY RCLONE_S3_PROVIDER=Other RCLONE_S3_ENDPOINT="https://$p" RCLONE_S3_NO_CHECK_BUCKET=true
   rclone copy ~/rescatado ":s3:$b"
   ```

6. Cambia los cuatro secretos `B2_` en GitHub. Corre el **1** (sin marcar nada), el **2**
   y el **4**.
7. Corre el **3 Limpieza semanal**. Si vuelve a decir `ALERTA`, mira en la parte A qué
   copias hay. Si estás conforme con esas (por ejemplo, porque las borraste tú a propósito),
   córrela **una vez** marcando su casilla: acepta lo que falta y hace la lista de nuevo.
8. Genera la llave maestra otra vez, borra la llave de leer y borra el codespace.

## F. Si crees que robaron una llave

| Cuál | Qué hacer |
|---|---|
| `BD_CLAVE` | corre otra vez `sql/rol-respaldo.sql`; la vieja muere al momento. Pon la nueva en el secreto |
| Llave S3 de Supabase | **urgente**, puede borrar archivos: Storage → S3 → borra la llave, haz otra. Mira si falta algo; se recupera con la parte D |
| Llave de Backblaze | parte E entera. Si las copias están bien (parte A), en el paso 3 usa la hora de ahora |
| Contraseña de restic | no basta con cambiarla: quien la tuvo pudo bajar copias. Cambia también la llave de Backblaze y pide ayuda para empezar otro almacén |
| Cuenta de GitHub | todas las de arriba |

## G. Un trabajo salió en rojo

Ábrelo y busca la línea que empieza con `FALLA`. El registro no enseña claves ni datos, así
que esa línea se la puedes pasar a Claude.

| Dice | Qué es | Qué hacer |
|---|---|---|
| `faltan estos secretos` | falta un secreto o el nombre está mal escrito | ponlo; el nombre es exacto |
| `password authentication failed` | `BD_CLAVE` o `BD_USUARIO` mal | `BD_USUARIO` empieza con `respaldo.`; si no, saca clave nueva |
| `la contraseña de restic ... no es la de este almacen` | `RESTIC_CLAVE` mal pegada | pégala de nuevo desde tu gestor |
| `no hay almacen de copias` | alguien lo vació, o es la primera vez | parte E |
| `ALERTA` | faltan copias | parte E |
| `la llave de B2 puede hacer de mas` | se cambió por una que puede borrar | parte 4 de los pasos |
| `row-level security` | el usuario `respaldo` perdió su permiso | corre otra vez `sql/rol-respaldo.sql` |
| `lo restaurado NO es igual` | **importante**: la copia no cuadra | corre el 1 y luego el 4. Si se repite, pide ayuda ese mismo día |
| `la ultima copia` es vieja | el respaldo no está corriendo | mira los trabajos 1 y 2 |
| se cortó instalando algo | internet o la página de descarga | córrelo otra vez en una hora |

Un rojo suelto que a la siguiente sale verde no es grave. Dos seguidos, sí.

## Sin GitHub

Todo se puede abrir desde cualquier computadora con restic 0.20 o más nuevo:

```
export RESTIC_REPOSITORY="s3:https://B2_PUNTO/B2_BUCKET"
export AWS_ACCESS_KEY_ID="B2_LLAVE_ID" AWS_SECRET_ACCESS_KEY="B2_LLAVE_SECRETA"
restic snapshots                                   # pide la contraseña
restic restore latest --tag base --target base
restic restore latest --tag archivos --target archivos
```

La base se carga en un Supabase nuevo así (es la forma que documenta Supabase), desde la
carpeta donde están los archivos:

```
psql --single-transaction --variable ON_ERROR_STOP=1 \
  --file roles.sql --file esquema.sql \
  --command 'SET session_replication_role = replica' --file datos.sql \
  --dbname "LA CADENA DE CONEXION DEL PROYECTO NUEVO"
psql --file personalizado.sql --dbname "LA MISMA"   # "already exists" aquí es normal
```
