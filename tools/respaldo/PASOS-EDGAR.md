# Poner en marcha el respaldo (una sola vez)

Se hace desde el iPad, en Safari. Son unos 45 minutos, los últimos 10 casi todo espera; si alguna
cuenta pide confirmar correo o teléfono, un poco más. Ve en orden.

**Antes de empezar:** abre una nota nueva en tu **gestor de contraseñas** (la
app Contraseñas del iPad sirve). Ahí vas a guardar cada clave. No las mandes
por chat ni por correo, tampoco a Claude.

Los menús de estas páginas cambian de nombre a veces. Si un botón no se llama
igual, busca el parecido; si no aparece, para y pregunta.

---

## Parte 1. La contraseña de las copias (2 min)

1. En tu gestor de contraseñas crea una entrada nueva: **RESTIC_CLAVE**.
2. Deja que él invente la contraseña (larga, 20 letras o más, sin espacios).
3. Escríbela también **en papel** y guárdala fuera de la oficina.

> Si esta contraseña se pierde, las copias no las puede abrir **nadie**: ni
> Backblaze, ni GitHub, ni Claude. No existe "olvidé mi contraseña".

## Parte 2. Backblaze: la cuenta (4 min)

1. Entra a **backblaze.com** y crea una cuenta de **B2 Cloud Storage**. Elige
   una región de Estados Unidos.
2. En los ajustes de la cuenta enciende la **verificación en dos pasos**.
3. Pon una **tarjeta**, aunque no la pida: a los dos o tres meses se pasa de los 10 GB
   gratis, y sin tarjeta o con un tope muy bajo las copias dejarían de subir. Serán unos 30
   o 40 centavos al mes (la cuenta está en `LEEME.md`). En **Caps & Alerts** pon un tope de
   almacenamiento (*Storage*) que deje guardar al menos 200 GB, y revisa que tu correo reciba los avisos.
   **Ese tope limita solo lo que se guarda.** Quien robara la llave podría además bajar las copias
   muchas veces (no puede leerlas), y eso va aparte: en la misma página pon también los topes de cada
   día para las bajadas (*Bandwidth*) y las operaciones (*Class B* y *Class C*). Un dólar al día en
   cada uno sobra para los trabajos; si un día haces un rescate y no alcanza, lo subes.
4. Abre **Application Keys**. Toca **Generate New Master Application Key**.
   Verás dos valores: *keyID* y *applicationKey*. Cópialos a tu nota: se usan
   una vez, en la parte 4.

No crees el almacén (bucket) ni otra llave a mano: la página de Backblaze solo
hace llaves que pueden borrar, y esa es justo la que no queremos.

## Parte 3. El repositorio privado (3 min)

1. En **github.com**, arriba a la derecha, foto → **Settings** → **Password and
   authentication**: la verificación en dos pasos debe decir **Enabled**.
2. Toca **+** → **New repository**. Dueño: **tu cuenta personal**. Nombre: el que
   quieras, por ejemplo `respaldo`.
3. Marca **Private**. Marca **Add a README file**. Toca **Create repository**.
4. Comprueba que junto al nombre diga **Private**.

## Parte 4. Copiar los archivos y crear el almacén (5 min)

1. En el repositorio nuevo: botón verde **Code** → pestaña **Codespaces** →
   **Create codespace on main**. Tarda un minuto. Verás una pantalla con un
   espacio negro abajo: la **terminal**.
2. **Pídele a Claude esta línea ya rellena**; no la llenes tú. Lleva la dirección del
   repositorio de la app y el número exacto (40 letras y números) de la versión revisada:
   así entra eso y nada más, aunque alguien cambie algo después. Pégala en la terminal y
   toca Enter:

   ```
   git init -q /tmp/app && git -C /tmp/app fetch -q --depth 1 DIRECCION COMMIT && git -C /tmp/app checkout -q FETCH_HEAD && cp -r /tmp/app/tools/respaldo/repo-privado/. . && cp /tmp/app/tools/respaldo/*.md . && git add -A && git commit -m "Respaldo" && git push
   ```

   Bien: termina con una línea que dice `main -> main`.

   Si dice `refusing to allow` y `workflow`: GitHub no dejó subir los seis trabajos desde
   aquí. Pega esto para subir lo demás:

   ```
   git rm -rq --cached .github && git commit -q --amend -m "Respaldo" && git push
   ```

   y pon los seis a mano, uno por uno: en la app, carpeta
   `tools/respaldo/repo-privado/.github/workflows`, abre el archivo y toca el botón de
   copiar. En tu repositorio privado: **Add file** → **Create new file**, de nombre
   `.github/workflows/` y el mismo nombre del archivo, pega y toca **Commit changes**.
3. Pega esto y toca Enter:

   ```
   scripts/crear-bucket-b2.sh
   ```

4. Te pide el *keyID* y la *applicationKey* de la llave maestra. Pégalos (**no se
   ven** al pegar; es normal) y toca Enter cada vez.
5. Bien: salen tres líneas y cuatro valores.

   ```
   1. Bucket creado, con cerrojo de 30 dias y regla de 400 dias.
   2. Llave del respaldo creada.
   3. Comprobado: ni la llave del respaldo ni la maestra pueden borrar una copia recien subida.
   ```

   Guarda los cuatro valores en tu nota: `B2_PUNTO`, `B2_BUCKET`, `B2_LLAVE_ID`,
   `B2_LLAVE_SECRETA`. El último no se vuelve a ver. Luego escribe `clear` y Enter.
6. Si dice `FALLA`, no sigas: copia **solo esa línea** y pregúntale a Claude.
7. Vuelve a Backblaze → **Application Keys** → genera otra vez la llave maestra.
   Así la que pegaste deja de servir. La nueva no hace falta guardarla.
8. En **github.com/codespaces** borra el codespace (tres puntos → **Delete**).

### Qué queda marcado en Backblaze (para comprobarlo con los ojos)

En **Buckets**, tu almacén debe decir:

- Files in Bucket: **Private**
- Object Lock: **Enabled**, política por defecto **Compliance**, **30 days**
- Lifecycle Settings: regla propia, **400** días desde esconder hasta borrar, y
  **nada** en "días hasta esconder"

En **Application Keys**, la llave `respaldo-sin-borrar` **no** debe tener
`deleteFiles`, `bypassGovernance`, `writeBuckets` ni `writeKeys`.

## Parte 5. Supabase: la llave de la base y la de los archivos (4 min)

**La base**

1. En tu proyecto de Supabase abre **SQL Editor** → consulta nueva.
2. Pega **todo** el texto del archivo `sql/rol-respaldo.sql` (está en tu
   repositorio privado) y toca **Run**.
3. Sale una tabla con una sola clave larga. Guárdala como `BD_CLAVE`. No se
   vuelve a ver; si la pierdes, corre el texto otra vez y sale una nueva.
   Si el SQL Editor te ofrece guardar la consulta, no pasa nada: la clave no
   está en el texto.
4. Arriba toca **Connect** → **Session pooler**. De ahí salen dos valores:
   - `BD_SERVIDOR`: el *host*, termina en `pooler.supabase.com`.
   - `BD_USUARIO`: el *user* dice `postgres.` y unas letras. Cambia `postgres`
     por `respaldo` y deja el punto y las letras: `respaldo.xxxxxxxx`.

   Tiene que ser **Session pooler** (puerto 5432). "Direct connection" no sirve
   desde GitHub y "Transaction pooler" tampoco.

**Los archivos**

5. Abre **Storage** → ajustes / configuración de **S3**. Arriba hay un interruptor de la
   conexión por S3 (*S3 protocol connection*): tiene que estar **encendido**. Si lo
   enciendes tú, toca **Save**.
   - `S3_PUNTO`: el *Endpoint* completo, termina en `/storage/v1/s3`.
   - `S3_REGION`: la *Region*.
6. Toca **New access key**, nombre `respaldo`. Guarda *Access key ID* como
   `S3_LLAVE_ID` y *Secret access key* como `S3_LLAVE_SECRETA`.

> Esta llave de archivos puede cambiar y borrar los archivos vivos: Supabase no
> ofrece una de solo lectura. No la uses en ningún otro sitio.

## Parte 6. healthchecks.io: los avisos (4 min)

1. Entra a **healthchecks.io** y crea una cuenta con el correo que sí lees.
2. Crea cuatro *checks*. En cada uno, en **Schedule** elige **Cron**, zona **UTC**:

   | Nombre | Cron | Grace time | Secreto |
   |---|---|---|---|
   | base | `23 */6 * * *` | 3 hours | `AVISO_BASE` |
   | archivos | `47 7 * * *` | 5 hours | `AVISO_ARCHIVOS` |
   | limpieza | `17 9 * * 0` | 8 hours | `AVISO_LIMPIEZA` |
   | prueba | `17 11 * * 0` | 8 hours | `AVISO_PRUEBA` |

3. Cada uno tiene su dirección (*ping URL*), empieza con `https://hc-ping.com/`.
   Cópiala entera: ese es el valor del secreto.

## Parte 7. Poner los secretos en GitHub (5 min)

En el repositorio **privado**: **Settings** → **Secrets and variables** →
**Actions** → **New repository secret**. Uno por uno: el nombre **exacto** en
*Name*, el valor en *Secret*, y **Add secret**. Son 16:

- [ ] `BD_SERVIDOR`
- [ ] `BD_USUARIO`
- [ ] `BD_CLAVE`
- [ ] `S3_PUNTO`
- [ ] `S3_REGION`
- [ ] `S3_LLAVE_ID`
- [ ] `S3_LLAVE_SECRETA`
- [ ] `B2_PUNTO`
- [ ] `B2_BUCKET`
- [ ] `B2_LLAVE_ID`
- [ ] `B2_LLAVE_SECRETA`
- [ ] `RESTIC_CLAVE`
- [ ] `AVISO_BASE`
- [ ] `AVISO_ARCHIVOS`
- [ ] `AVISO_LIMPIEZA`
- [ ] `AVISO_PRUEBA`

Si te equivocas en uno, ábrelo con el lápiz y pégalo de nuevo. Si olvidas uno, el
trabajo te dice cuál falta.

Además: foto → **Settings** → **Notifications** → **Actions**: deja encendido el
correo de los trabajos que fallan. Es el segundo aviso.

## Parte 8. La primera vez, a mano (10 min, casi todo espera)

En el repositorio privado abre **Actions**. Si pide activar los *workflows*, di que
sí. Corre estos en orden, **esperando a que cada uno termine**. Para correr uno: tócalo
en la lista de la izquierda → **Run workflow** → **Run workflow**.

Los tres primeros traen una casilla que se marca **esta vez y nunca más** (la del 3, solo si
`RESTAURAR.md` te lo pide). Es como decirles
"es normal que todavía no haya nada". Cada trabajo comprueba que sea verdad: mira que en el
bucket no haya nada escondido debajo y escribe qué aceptó (`se acepto SOLO esto: ...`). Marcada
otro día no tapa ningún aviso: si hay algo escondido, la casilla no cuenta.

El 1, antes de crear nada, prueba algo que **solo se puede saber con tu cuenta de verdad**: que
Backblaze enseña lo escondido y deja traerlo de vuelta. De eso depende poder rescatar las copias
si te roban la llave. (Se probó con un almacén de imitación, no con Backblaze.) Si sale rojo con
`Backblaze no enseña lo que esta escondido`, córrelo otra vez; si se repite, **no sigas** y
pásale esa línea a Claude.

1. **1 Respaldo de la base**, marcando **"Marcar SOLO la primera vez"**.
2. **2 Respaldo de los archivos**, marcando **"Marcar SOLO la primera vez"**.
3. **3 Limpieza semanal**, marcando **"Marcar SOLO la primera limpieza..."**. Deja anotada la
   primera lista de copias.
4. **4 Prueba de restauracion** (este no tiene casilla)

Si uno sale rojo o se corta, arregla lo que diga y córrelo otra vez **con** su casilla.
Cuando ya salió verde, no la vuelvas a marcar. Si alguno corrió solo a su hora antes de que
llegaras a él y salió rojo con `ALERTA`, no es un ladrón: es que faltaba la casilla.

**Cómo se ve cuando está bien:** círculo verde con una palomita. Si lo abres, al
final dice `TERMINO BIEN`. El 1 dice cuántas tablas y filas guardó:

```
volcado: 120 tablas, 45000 filas, 60 MB
copia 'base' guardada y cifrada: 1a2b3c4d
TERMINO BIEN
```

y el 4, que es el que de verdad cuenta:

```
base restaurada IGUAL: 120 tablas, 45000 filas
archivos: 900 archivos y 1000000000 bytes, igual que al respaldar
muestra: 40 iguales byte a byte a Storage, 0 borrados o cambiados despues de la copia
TERMINO BIEN
```

(Los números serán los tuyos.) En healthchecks.io los cuatro quedan en verde.

**Prueba la contraseña del papel y lo escondido (3 min). No te la saltes:** GitHub usa la que pegaste
en el secreto. Si ahí se coló un error, o lo hay en el papel, todo saldría en verde y te
enterarías el día malo.

1. **Code** → **Codespaces** → **Create codespace on main**. En la terminal, una línea a la
   vez:

   ```
   scripts/instalar.sh
   scripts/bajar-copia.sh clave
   ```

2. Pide cinco valores. Los cuatro primeros, pégalos de tu gestor. La `RESTIC_CLAVE`,
   **escríbela mirando el papel** (no se ve mientras escribes).
3. Bien: salen **estas dos líneas** (con la hora delante). No baja ninguna copia.

   ```
   la contraseña que escribiste SI abre las copias (la ultima de la base es del ...)
   lo escondido SI se ve y SI se puede traer de vuelta (probado con el archivo de prueba escondido)
   ```

   Si la segunda no sale, o dice `NO SIGAS`: corre otra vez la última línea del paso 1. Si se
   repite, avísale a Claude **ese mismo día**: las copias se guardan, pero si alguien las
   escondiera no se podrían rescatar con esta guía.
4. Si dice `no es la de este almacen`, prueba otra vez pegando la del gestor. Si esa abre,
   el papel está mal: corrígelo. Si tampoco abre, avísale a Claude **ese mismo día**: hay
   que empezar el almacén de nuevo ahora que no se pierde nada.
5. Borra el codespace (github.com/codespaces → tres puntos → **Delete**).

**Anota la fecha de la copia más vieja (1 min).** Corre **6 Ver las copias guardadas** y
ábrelo. La última línea dice `La mas vieja: base 2027-01-31 (1a2b3c4d), archivos ...`. Escribe
las dos fechas **y los dos números** en el mismo papel de la contraseña: es el primer renglón de
la tabla de `RESTAURAR.md`, parte B, paso 6. Cada mes se compara.

**Si sale rojo:** ábrelo, busca la línea que empieza con `FALLA` y mira la tabla del
final de `RESTAURAR.md`.

**Comprueba que el aviso llega:** en healthchecks.io abre `base` y manda un aviso de
prueba desde **Integrations** → tu correo → **Test**. Si no llega, mira en spam.

## Después

- **Cada mes** (30 minutos): el ensayo entero de `RESTAURAR.md`, parte B, y al final
  comparar la copia más vieja, fecha y número, con la del papel. Ponlo en el calendario.
- **Cada tres meses** (3 minutos): prueba otra vez la contraseña del papel, como al final
  de la parte 8. Verla escrita no basta: hay que comprobar que abre. Tienen que salir las mismas
  dos líneas. (Pasados unos 13 meses, la segunda termina en `un candado que restic ya quito`: está
  bien.)
- Si llega un correo de healthchecks.io o de GitHub, no lo dejes para después: abre el trabajo
  en rojo. Si dice `ALERTA`, haz la parte E aunque el siguiente haya salido verde. Lo que alguien
  esconda se puede recuperar durante 400 días, pero cada día que pasa es más difícil saber
  qué copias son las buenas.
