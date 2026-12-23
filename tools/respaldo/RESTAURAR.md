# Restaurar

> **Si se pierde la contraseña de restic (`RESTIC_CLAVE`), las copias no las puede
> leer nadie.** Ni Backblaze, ni GitHub, ni Claude. GitHub la tiene guardada pero no
> la enseña. Mientras los trabajos sigan corriendo y la app siga viva, se arregla
> empezando un almacén nuevo con otra contraseña: parte E, paso 4; cambia los secretos
> `B2_` y `RESTIC_CLAVE`, y haz la parte 8 de `PASOS-EDGAR.md` entera, con sus casillas. Si se pierde la contraseña **y** la app, no hay remedio.

¿Qué pasó?

- Quiero ver qué copias hay → **A**
- Toca el ensayo del mes → **B**
- Se perdió la app o el proyecto de Supabase → **C**
- Solo necesito un archivo, o unos datos → **D**
- Alguien borró o tapó las copias, o llegó una `ALERTA` → **E**
- Creo que robaron una llave → **F**
- Un trabajo salió en rojo → **G**

---

## A. Ver qué copias hay

Repositorio privado → **Actions** → **6 Ver las copias guardadas** → **Run workflow**.
Al abrirlo sale la lista: número, tipo y fecha (hora UTC).

```
1a2b3c4d  base  2027-01-31 12:23 UTC
...
La mas vieja: base 2027-01-31, archivos 2027-01-31
```

La última línea es la que se compara cada mes con el papel (parte B, paso 6).

## B. El ensayo de cada mes (unos 30 minutos)

La prueba del domingo monta la copia en un Postgres cualquiera. Este ensayo la monta en
un Supabase de verdad, que es lo que harías el día malo.

**1. Un proyecto nuevo y vacío.** En Supabase: **New project**, nombre `ensayo`, misma
región. Guarda la contraseña de la base que pongas. **Nunca** uses un proyecto que tenga
algo dentro (el trabajo se niega si ve tablas). Se cobra por hora, centavos: bórralo el
mismo día.

- En la misma pantalla de crear, en **Data access** (a veces dentro de *Security*):
  - **Enable Data API**: marcada (la app la necesita).
  - **Grant API access to new tables automatically**: **sin marcar**.
  - **Enable RLS on new tables automatically**: **sin marcar**. Con ella, el trabajo se
    niega a empezar. Las reglas de seguridad vuelven solas con la copia.
- Espera a que esté listo. En **Database** → **Extensions** enciende las que use la app y
  no vengan encendidas. Las de siempre se encienden solas; si falta alguna, el trabajo
  dice cuál en la línea `extensiones que el proyecto nuevo todavia no tiene`.

- En **Storage** → ajustes, sube el límite de tamaño por archivo si tienes archivos
  grandes. En el plan gratis el límite es bajo: si no caben, el trabajo falla en
  "subiendo los archivos", aunque la base haya vuelto bien. No hace falta empezar de
  nuevo: arregla el límite y corre el **5** otra vez marcando **Solo los archivos**.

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
fichas devueltas (dueño, fechas y tipo): 900
  fn_verificar_cadena():
    ...: bien
TERMINO BIEN
```

**4. Mirar con tus ojos.** En el proyecto **ensayo**, **SQL Editor**:

```sql
select * from fn_verificar_cadena();
```

La columna `ok` debe decir `true` en todas las filas. Después abre **Storage** y abre un
plano, un recibo y una foto. En el **primer** ensayo, entra además a la app con la cuenta
de un empleado (la app apuntando al ensayo; pídeselo a Claude) y mira que vea sus fotos.

**5. Recoger.** Borra el proyecto **ensayo** (**Settings** → **General** → **Delete
project**; lee dos veces el nombre). Borra los siete secretos `DESTINO_`. Anota la fecha.

**6. ¿La copia más vieja sigue ahí? (2 minutos, con papel).** Los avisos los da un programa, y
quien tuviera todas tus llaves podría engañarlo. Tu papel no lo puede cambiar nadie. Por eso
este paso no se salta, aunque todo esté en verde.

1. Corre **6 Ver las copias guardadas** (parte A) y mira la última línea, `La mas vieja`.
2. Compárala con lo que escribiste el mes pasado, y escribe el renglón de hoy. Copia esta
   tabla en el papel de la contraseña (**no** la guardes en GitHub):

   | Día que miré | La más vieja de la base | La más vieja de los archivos |
   |---|---|---|
   | | | |
   | | | |

3. ¿Está bien?

   | Llevas con el respaldo | Lo normal |
   |---|---|
   | menos de un año | es **la misma** del mes pasado: el día en que empezaste |
   | más de un año | avanza **un mes** cada mes: siempre es de hace unos 11 o 12 meses |

   Si dice una fecha **más nueva** que eso, alguien quitó historia: parte E, ese mismo día.
4. Mira la lista de arriba abajo: de los últimos 12 meses (o desde que empezaste) tiene que
   haber **al menos una copia de la base y una de archivos por cada mes**. Si falta un mes
   entero, parte E.
5. En la página principal del repositorio privado toca **Commits** (el reloj). Solo debe haber
   los que hiciste tú. Uno que no reconoces: parte F, "Cuenta de GitHub".

No enciendas los trabajos programados ni pongas claves del Vault en el ensayo:
empezaría a llamar a los servicios de verdad.

## C. El día malo: levantar la app otra vez

1. Haz la parte B, pasos 1 a 4, con un proyecto en tu **plan de pago**, nombre definitivo.
   Si lo de hoy ya estaba dañado cuando se copió, elige una copia anterior: mira el número
   en la parte A y ponlo en "Numero de la copia de la base".
2. **Vault.** En el panel de Supabase, **Integrations** → **Vault** → **Add new secret**,
   una por cada clave (los nombres están en `vault-nombres.txt`, parte D). Hazlo ahí, con
   los botones, y **no** con una orden en el SQL Editor: lo que se escribe en el editor
   puede quedar guardado sin cifrar, en su historial y en los registros.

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

## E. Si alguien borró o tapó las copias

Con la llave robada se pueden **esconder** las copias o **taparlas** con basura del mismo
nombre. Se nota así:

- Escondidas: un trabajo dice `no hay almacen de copias` o `ALERTA`, o la fecha de la copia más
  vieja no es la de tu papel (parte B, paso 6).
- Tapadas: `FALLA en "guardar-...`, `no se pudo bajar la copia`, `no se pudo leer la copia`
  o `no se pudo leer la lista de copias`, **y se repite** en la corrida siguiente.

Qué quiere decir cada `ALERTA`:

| Dice | Qué pasó |
|---|---|
| `faltan N copias que nadie debia borrar` | había copias que ya no están, y no las quitó la limpieza |
| `no esta la lista que deja cada limpieza` | desapareció la lista con que se comprueba lo anterior. Solo es normal en la primera limpieza de todas |
| `la lista de la ultima limpieza es vieja` | o la limpieza lleva más de dos semanas sin terminar bien (mira sus rojos en **Actions**), o alguien escondió las listas nuevas |
| `no habia ninguna copia anterior` | el trabajo no encontró otra copia de su tipo. Solo es normal en la primera de todas |

¿Estás poniendo el respaldo en marcha hoy? Entonces no es un ladrón: te faltó marcar la
casilla (`PASOS-EDGAR.md`, parte 8). **En cualquier otro momento no marques ninguna casilla
para que se quite el rojo:** primero sigue estos pasos.

Las copias buenas no están perdidas: siguen debajo **400 días**, contados desde ese
momento.

1. **Cierra la puerta.** En Backblaze → **Application Keys**, borra la llave
   `respaldo-sin-borrar`. Cambia la contraseña de GitHub y de Backblaze.
   **No borres el bucket ni toques sus reglas.**
2. Averigua **cuándo** fue: en **Actions**, busca el **primer** rojo y usa la hora del
   último trabajo que salió bien **antes** de ese. (Si lo descubriste con el papel y no hay
   rojos, usa el día que lo miraste y estaba bien.) Las copias hechas después del sabotaje
   no sirven aunque salieran en verde: se apoyan en los bultos tapados.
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

6. Cambia los cuatro secretos `B2_` en GitHub. Corre el **1**, el **2** y el **4**, sin
   marcar nada.
7. Corre el **3 Limpieza semanal**. Si vuelve a decir `ALERTA`, mira en la parte A qué
   copias hay y compáralas con tu papel. Solo si estás conforme con esas (por ejemplo, porque
   borraste alguna tú a propósito), córrela **una vez** marcando su casilla: acepta lo que
   falta y hace la lista de nuevo. Con eso dejan de avisar también el 1 y el 2.
8. Genera la llave maestra otra vez, borra la llave de leer y borra el codespace.

## F. Si crees que robaron una llave

| Cuál | Qué hacer |
|---|---|
| `BD_CLAVE` | **urgente**: los seis pasos de abajo |
| Llave S3 de Supabase | **urgente**, puede borrar archivos: Storage → S3 → borra la llave, haz otra. Mira si falta algo; se recupera con la parte D |
| Llave de Backblaze | parte E entera. Si las copias están bien (parte A), en el paso 3 usa la hora de ahora |
| Contraseña de restic | no basta con cambiarla: quien la tuvo pudo bajar copias. Cambia también la llave de Backblaze y pide ayuda para empezar otro almacén |
| Una dirección de healthchecks.io (`AVISO_`) | en healthchecks.io borra ese aviso (*check*), crea otro igual (tabla de la parte 6 de los pasos) y pon la dirección nueva en el secreto. Mira en **Actions** que los respaldos sí hayan corrido |
| Cuenta de GitHub | todas las de arriba |

**Si fue `BD_CLAVE`**, el ladrón pudo leer todo, también lo que sirve para entrar como
otra persona. Cambiar la clave no basta:

1. Corre otra vez `sql/rol-respaldo.sql` en el SQL Editor. Hace una clave nueva y corta a
   quien estuviera conectado con la vieja. Pon la nueva en el secreto.
2. Saca a todos de la app. En el SQL Editor: `delete from auth.sessions;` Todos tendrán que
   entrar otra vez. Lo que ya estaba abierto puede aguantar hasta una hora.
3. Pide a todos una contraseña **nueva**, empezando por los administradores.
4. Los administradores quitan su segundo factor y lo ponen de nuevo.
5. Cambia cualquier clave escrita dentro de una tabla o de un trabajo programado. Pídele a
   Claude la lista de dónde hay.
6. Pídele a Claude que revise los movimientos raros desde el día del robo.

## G. Un trabajo salió en rojo

Ábrelo y busca la línea que empieza con `FALLA`. El registro no enseña claves ni datos, así
que esa línea se la puedes pasar a Claude.

| Dice | Qué es | Qué hacer |
|---|---|---|
| `faltan estos secretos` | falta un secreto o el nombre está mal escrito | ponlo; el nombre es exacto |
| `password authentication failed` | `BD_CLAVE` o `BD_USUARIO` mal | `BD_USUARIO` empieza con `respaldo.`; si no, saca clave nueva |
| `la contraseña de restic ... no es la de este almacen` | `RESTIC_CLAVE` mal pegada | pégala de nuevo desde tu gestor |
| `no hay almacen de copias` | alguien lo vació, o es la primera vez | parte E |
| `ALERTA` | faltan copias, o la lista con que se comprueban. La copia de hoy sí quedó guardada (si salió en el 1 o el 2), y seguirá en rojo hasta que lo atiendas | parte E: ahí está qué quiere decir cada una |
| `el bucket ya no guarda lo escondido 400 dias` | alguien cambió la regla en tu cuenta de Backblaze | **urgente**: cambia la contraseña de Backblaze. En **Buckets** → **Lifecycle Settings** pon otra vez 400 días desde esconder hasta borrar, y nada en "días hasta esconder". Luego mira la parte A |
| `FALLA en "guardar-...`, `no se pudo bajar la copia`, `no se pudo leer la copia` o `no se pudo leer la lista de copias` | puede ser internet, o que alguien **tapó** las copias | córrelo otra vez. Si se repite, parte E, con una hora anterior al **primer** rojo |
| `el candado era de un trabajo que murio: quitado` | nada: un trabajo anterior se cortó y este lo arregló solo | nada |
| `already locked` o `codigo 11` | otro trabajo está usando las copias | espera una hora y córrelo otra vez; el candado se quita solo |
| `no cabe en el disco` o `se lleno el disco` | los archivos ya pesan más que el disco del equipo de GitHub | lo guardado sigue bien. Avísale a Claude esta semana |
| `Enable RLS on new tables automatically` | el proyecto nuevo se creó con esa casilla | bórralo y haz otro sin ella (parte B.1). O, si es nuevo y está vacío, en SU SQL Editor: `drop event trigger if exists ensure_rls; drop function if exists public.rls_auto_enable();` y corre el 5 otra vez |
| `Solo los archivos` | la base volvió bien; fallaron los archivos | arregla lo que diga (casi siempre el límite de tamaño, parte B.1) y corre el 5 marcando esa casilla |
| `ya tiene tablas` | ese proyecto ya tiene la base dentro | si antes falló en los archivos, marca **Solo los archivos**. Si no, haz otro proyecto vacío |
| `la llave de B2 puede hacer de mas` | se cambió por una que puede borrar | parte 4 de los pasos |
| `row-level security` | el usuario `respaldo` perdió su permiso | corre otra vez `sql/rol-respaldo.sql` |
| `lo restaurado NO es igual` | **importante**: la copia no cuadra | corre el 1 y luego el 4. Si se repite, pide ayuda ese mismo día |
| `la ultima copia` es vieja | el respaldo no está corriendo | mira los trabajos 1 y 2 |
| se cortó instalando algo | internet o la página de descarga | córrelo otra vez en una hora |

Un rojo suelto que a la siguiente sale verde no es grave. Dos seguidos, sí.

## Sin GitHub

Todo se puede abrir desde cualquier computadora con restic 0.20 o más nuevo:

En una Mac, escribe antes `bash` y Enter. Pega primero estas líneas, una a una; cada una pide un valor y **no se ve** al pegarlo.
(No escribas claves dentro de una orden: quedarían en el historial de la terminal.)

```
read -rsp "B2_PUNTO: " p; echo; read -rsp "B2_BUCKET: " b; echo
read -rsp "B2_LLAVE_ID: " AWS_ACCESS_KEY_ID; echo; read -rsp "B2_LLAVE_SECRETA: " AWS_SECRET_ACCESS_KEY; echo
export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY RESTIC_REPOSITORY="s3:https://$p/$b"
```

Y luego:

```
restic snapshots                                   # pide la contraseña de restic
restic restore latest --tag base --target base
restic restore latest --tag archivos --target archivos
```

La base se carga en un Supabase nuevo así (es la forma que documenta Supabase), desde la
carpeta donde están los archivos:

```
read -rp "host del Session pooler: " PGHOST; read -rp "user (postgres.xxxx): " PGUSER
read -rsp "Contraseña de la base nueva: " PGPASSWORD; echo
export PGHOST PGUSER PGPASSWORD PGPORT=5432 PGDATABASE=postgres PGSSLMODE=require
psql --single-transaction --variable ON_ERROR_STOP=1 \
  --file roles.sql --file CARPETA/sql/sin-permisos-automaticos.sql --file esquema.sql \
  --command 'SET session_replication_role = replica' --file datos.sql
psql --file personalizado.sql                       # "already exists" aquí es normal
psql --file CARPETA/sql/llenar-vistas.sql
```

`CARPETA` es donde tengas los archivos de `repo-privado` (están también en el repositorio
de la app). **No te saltes `sin-permisos-automaticos.sql`:** sin él, tablas y funciones
que estaban cerradas pueden quedar abiertas a cualquiera.

Así los archivos se suben a mano y quedan sin su dueño. Si tienes un Linux con Postgres 17,
es mejor correr `scripts/restaurar-supabase.sh`, que lo hace todo.
