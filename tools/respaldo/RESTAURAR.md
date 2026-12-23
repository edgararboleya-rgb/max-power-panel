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
- Alguien borró o tapó las copias, o un trabajo dijo `ALERTA` → **E**
- Creo que robaron una llave → **F**
- Un trabajo salió en rojo → **G**

---

## A. Ver qué copias hay

Repositorio privado → **Actions** → **6 Ver las copias guardadas** → **Run workflow**.
Al abrirlo sale la lista: número, tipo y fecha (hora UTC).

```
1a2b3c4d  base  2027-01-31 12:23 UTC
...
La mas vieja: base 2027-01-31 (1a2b3c4d), archivos 2027-01-31 (5e6f7a8b)
```

La última línea (fecha y número) es la que se compara cada mes con el papel (parte B, paso 6).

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
quien tuviera varias de tus llaves podría engañarlo. Tu papel no lo puede cambiar nadie. Por
eso este paso no se salta, aunque todo esté en verde.

1. Corre **6 Ver las copias guardadas** (parte A) y mira la última línea, `La mas vieja`.
2. Compárala con lo que escribiste el mes pasado, la fecha **y el número**, y escribe el
   renglón de hoy. Copia esta tabla en el papel de la contraseña (**no** la guardes en GitHub):

   | Día que miré | Base: fecha y número | Archivos: fecha y número |
   |---|---|---|
   | | | |
   | | | |

   Haz además una **captura de pantalla** de la lista entera y guárdala con tus fotos (son
   fechas y números, no hay secretos). Sirve para comparar el resto de la lista.

3. ¿Está bien?

   | Llevas con el respaldo | Lo normal |
   |---|---|
   | menos de un año | **la misma** del mes pasado, fecha y número: el día en que empezaste |
   | más de un año | avanza **un mes** cada mes: siempre es de hace unos 11 o 12 meses. El número cambia, pero tiene que estar en tu captura del mes pasado |

   Una fecha **más nueva** que eso, o la misma fecha con **otro número**: alguien quitó o
   falsificó historia. Parte E, ese mismo día.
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

Con la llave robada se pueden **esconder** las copias o **taparlas** con basura. Vienes aquí si:

- Un trabajo dice `ALERTA`, **aunque la siguiente corrida haya salido verde**, o
  `no hay almacen de copias`.
- Uno de estos sale **dos veces seguidas**: `FALLA en "guardar-...`, `FALLA en "liberar"`,
  `FALLA en "revisar"`, `no se pudo leer la lista de copias`, `no se pudo bajar la copia`,
  `no se pudo leer la copia`, `no se pudo abrir el almacen`.
- Dice que la contraseña de restic `no es la de este almacen` y tú no la cambiaste: pueden
  haber escondido el archivo de llaves de las copias.
- Tu papel no cuadra (parte B, paso 6), o la lista de la parte A sale mucho más corta que otras
  veces aunque los trabajos estén en verde.

Qué quiere decir cada `ALERTA`:

| Dice | Qué pasó | ¿Puede no ser un ladrón? |
|---|---|---|
| `la copia anterior ... es de hace N horas` | falta un rato entero de copias | Sí, si el trabajo no corrió. Míralo como se explica abajo |
| `no hay copias de ... entre el ... y el ...` o `antes del ...` | falta un rato entero de copias, y la siguiente se guardó sin poder ver las de antes. Sale en cada corrida | Lo mismo |
| `en la ultima semana solo hay N copias` o `en la semana que termina el ... solo hay N copias` | faltan varias copias de esos días | Lo mismo |
| `faltan N copias que nadie debia borrar` | había copias que ya no están, y no las quitó la limpieza | Solo si las borraste tú |
| `no esta la lista que deja cada limpieza` | desapareció la lista con que se comprueba lo anterior | Solo si la limpieza todavía no ha terminado bien nunca |
| `la lista de la ultima limpieza es vieja` | la limpieza lleva más de dos semanas sin terminar bien, o escondieron las listas nuevas. Sale en cada corrida | Sí, si el trabajo **3** no corrió o sale en rojo: míralo igual, en **Actions** |
| `no habia ninguna copia anterior` | no encontró otra copia de su tipo | Solo en la primera de todas |

**Cómo saber si el trabajo no corrió.** En **Actions** toca el trabajo de esa copia (el 1 o el
2; el 3 si habla de la lista) y mira los días que faltan. Si ahí no hay corridas, o están en rojo,
es eso: averigua por qué fallaron y no hay nada que rescatar (si la `ALERTA` se repite, corre el 3
una vez con su casilla). Si ahí hay corridas **en verde**, o un rojo que dice `La de hoy si quedo
guardada`, esas copias existieron y alguien las escondió: sigue los pasos.

¿Estás poniendo el respaldo en marcha hoy? Entonces te faltó marcar la casilla
(`PASOS-EDGAR.md`, parte 8). **En cualquier otro momento no marques ninguna casilla para que se
quite el rojo.**

Las copias buenas no están perdidas: siguen debajo **400 días**, contados desde ese
momento.

1. **Cierra la puerta.** En Backblaze → **Application Keys**, borra la llave
   `respaldo-sin-borrar`. Cambia la contraseña de GitHub y de Backblaze.
   **No borres el bucket ni toques sus reglas.**
2. **Elige la hora.** Tiene que ser de **antes** del sabotaje. Un respaldo en verde **no** sirve
   de guía: puede salir verde después de que escondieran las viejas. La regla es una sola: **la
   última limpieza en verde de antes de la primera `ALERTA`.**
   - En **Actions**, mira los trabajos 1, 2 y 3 y busca la **primera** `ALERTA` de esta historia
     (aunque después haya verdes). Si no hubo ninguna, sirve el primero de los rojos seguidos que
     te trajeron aquí. Un rojo suelto de días antes **no** cuenta. Si lo descubriste con el papel,
     usa el último día en que el papel sí cuadraba.
   - Toca **3 Limpieza semanal** (a la izquierda) y abre la última con palomita **verde** de
     antes de ese día. Toca el trabajo `limpieza` y luego **Limpiar y revisar**. La última línea
     dice `hora buena para un rescate: 2027-01-31T09:25:10Z`. Cópiala.
   - ¿Ya no se ve el registro? (GitHub lo borra a los 90 días.) Usa el sábado anterior a esa
     limpieza, así: `2027-01-30T23:00:00Z`. ¿Nunca hubo una limpieza en verde? Pide ayuda.
3. Abre un codespace (parte D, paso 1) y corre `scripts/instalar.sh`. Hace falta una llave
   que pueda leer: en Backblaze → **Add a New Application Key**, solo ese bucket, tipo
   **Read Only**. Luego, con la hora del paso 2 en este formato (hora UTC):

   ```
   read -rsp "B2_PUNTO: " B2_PUNTO; echo; read -rsp "B2_BUCKET: " B2_BUCKET; echo
   read -rsp "ID de la llave de leer: " B2_LLAVE_ID; echo; read -rsp "Clave de la llave de leer: " B2_LLAVE_SECRETA; echo
   read -rsp "RESTIC_CLAVE: " RESTIC_CLAVE; echo
   export B2_PUNTO B2_BUCKET B2_LLAVE_ID B2_LLAVE_SECRETA RESTIC_CLAVE
   scripts/rescatar-escondidos.sh 2027-01-31T09:25:10Z ~/rescatado
   ```

   Lee lo que trae: cuántas copias y de qué fecha a qué fecha.

   ```
   trae 85 copias de base: de 2026-09-23 (numero 1a2b3c4d) a 2027-01-31T06:23 UTC
   trae 38 copias de archivos: de 2026-09-23 (numero 5e6f7a8b) a 2027-01-31T07:47 UTC
   trae la lista de la limpieza del 2027-01-31 y no falta ninguna de ella
   almacen rescatado, entero y completo en ...
   ```

   Si dice `INCOMPLETO` o `no esta entero`, **no lo uses**: esa hora es de después del sabotaje.
   Borra la carpeta (`rm -rf ~/rescatado`) y repite con la limpieza verde **anterior** a esa. Si
   cuatro domingos seguidos fallan, pide ayuda. Si no cabe en el codespace, hazlo en una
   computadora. (Las copias de después de esa hora no se pierden: siguen debajo en el bucket
   viejo. Si necesitas algo de esos días, díselo a Claude antes de que pasen los 400.)
4. **Un almacén nuevo.** Genera otra llave maestra y corre `scripts/crear-bucket-b2.sh`
   (parte 4 de `PASOS-EDGAR.md`). Guarda los cuatro valores nuevos.
5. **Sube lo rescatado** al nuevo:

   ```
   read -rsp "B2_PUNTO nuevo: " p; echo; read -rsp "B2_BUCKET nuevo: " b; echo
   read -rsp "B2_LLAVE_ID nueva: " RCLONE_S3_ACCESS_KEY_ID; echo; read -rsp "B2_LLAVE_SECRETA nueva: " RCLONE_S3_SECRET_ACCESS_KEY; echo
   export RCLONE_S3_ACCESS_KEY_ID RCLONE_S3_SECRET_ACCESS_KEY RCLONE_S3_PROVIDER=Other RCLONE_S3_ENDPOINT="https://$p" RCLONE_S3_NO_CHECK_BUCKET=true
   rclone copy ~/rescatado ":s3:$b"
   ```

6. Cambia los cuatro secretos `B2_` en GitHub. Corre el **1** y el **2**, sin marcar nada. Aquí
   es normal que cada uno salga en rojo **una** vez con `la copia anterior ... es de hace N
   horas`: son los días que faltan desde el rescate. Córrelos otra vez: verdes. (Si dicen `la
   lista de la ultima limpieza es vieja`, seguirán en rojo hasta el paso 7; la copia sí se
   guarda.) Luego el **4**.
7. **Compara la lista entera** (parte A) con el papel y con tu última captura, no solo la última
   línea. Tiene que haber:
   - la misma **más vieja**, con la misma fecha y el mismo número;
   - al menos **una copia de la base y una de archivos por cada mes**;
   - en los 30 días antes de la hora del rescate, **una por día** de cada tipo, y en los 7
     últimos, unas cuatro de la base cada día.

   Si falta algo de eso, vuelve al paso 2 con una limpieza anterior. Si está todo, corre el
   **3 Limpieza semanal**. Si dice `ALERTA: en la ultima semana solo hay...`, `en la semana que
   termina...` o `la lista ... es vieja`, son los mismos días que faltan: córrela **una vez**
   marcando su casilla. Si dice `faltan N copias`, **no** la
   marques (salvo que las borraras tú): algo quedó mal, pide ayuda.
8. Genera la llave maestra otra vez, borra la llave de leer y borra el codespace.

## F. Si crees que robaron una llave

| Cuál | Qué hacer |
|---|---|
| `BD_CLAVE` | **urgente**: los seis pasos de abajo |
| Llave S3 de Supabase | **urgente**, puede borrar archivos: Storage → S3 → borra la llave, haz otra. Mira si falta algo; se recupera con la parte D |
| Llave de Backblaze | parte E entera. Si no hay ningún rojo sin explicar, en el paso 2 usa la hora de ahora (hora UTC): el programa del paso 3 dice si está completo |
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
| `la contraseña de restic ... no es la de este almacen` | `RESTIC_CLAVE` mal pegada, o alguien escondió el archivo de llaves de las copias | si la acabas de poner o cambiar, pégala de nuevo desde tu gestor. Si nadie la tocó, o sigue igual, parte E |
| `no hay almacen de copias` | alguien lo vació, o es la primera vez | parte E |
| `ALERTA` | faltan copias, o la lista con que se comprueban | parte E, ese mismo día, **aunque la siguiente corrida salga verde**: ahí está qué quiere decir cada una |
| `el bucket ya no guarda lo escondido 400 dias` | alguien cambió la regla en tu cuenta de Backblaze | **urgente**: cambia la contraseña de Backblaze. En **Buckets** → **Lifecycle Settings** pon otra vez 400 días desde esconder hasta borrar, y nada en "días hasta esconder". Luego mira la parte A |
| `FALLA en "guardar-...`, `no se pudo bajar la copia`, `no se pudo leer la copia`, `no se pudo leer la lista de copias` o `no se pudo abrir el almacen` | puede ser internet, o que alguien **tapó** o escondió algo. La misma línea dice si la copia de hoy quedó guardada | córrelo otra vez. Si se repite, parte E |
| `FALLA en "liberar"` o `FALLA en "revisar"` | puede ser internet, o que falta o está tapado un bulto de las copias | corre el 3 otra vez. Si se repite, parte E |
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

Un rojo suelto que a la siguiente sale verde no es grave. Dos seguidos, sí. **Una `ALERTA` nunca
cuenta como un rojo suelto:** algunas salen una sola vez, y la corrida siguiente sale verde aunque
las copias sigan escondidas. Por eso, si llega un correo de falla, abre siempre ese rojo y mira
si dice `ALERTA`, aunque después llegue otro correo diciendo que ya está bien.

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
