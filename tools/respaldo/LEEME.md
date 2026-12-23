# Respaldo fuera de Supabase

## Qué es

Una copia automática de todo lo que guarda la app (la base de datos y los
archivos: planos, recibos, fotos), en otra empresa, cerrada con una
contraseña que solo tiene el dueño. Si Supabase se cae, si alguien borra algo
o si se pierde la cuenta, con esto se levanta todo otra vez.

- **Quién hace el trabajo:** GitHub, a su hora, sin que nadie toque nada.
- **Dónde quedan las copias:** en Backblaze B2, un almacén de archivos.
- **Cómo van:** cifradas antes de salir. Backblaze solo ve bultos cerrados.
- **Quién avisa si algo falla:** healthchecks.io, por correo. Avisa también si
  el respaldo simplemente *no corrió*, que es la falla que nadie nota.

| Trabajo | Cuándo (hora del Este, en invierno) | Qué hace |
|---|---|---|
| 1 Respaldo de la base | cada 6 horas: 1:23 y 7:23, mañana y tarde | la base entera, con roles y reglas |
| 2 Respaldo de los archivos | cada día, 2:47 am | todos los archivos |
| 3 Limpieza semanal | domingo, 4:17 am | quita lo viejo y revisa el almacén |
| 4 Prueba de restauración | domingo, 6:17 am | **monta la copia de verdad** y compara fila por fila |
| 5 Restaurar todo | a mano | una vez al mes en un proyecto de prueba, o el día malo |
| 6 Ver las copias | a mano | la lista |

En verano es una hora más tarde. GitHub a veces arranca con retraso; es normal.

**Cuánto se guarda:** todas las copias de 7 días, una por día de 30 días y una
por mes de 12 meses. Se guarda más de lo prometido, nunca menos: lo que se
quita sigue escondido 400 días en Backblaze (más de un año) antes de borrarse. Lo
mismo lo que esconda un ladrón.

**Lo peor que se puede perder:** 6 horas de datos y 1 día de archivos.

## Qué hay en esta carpeta

- `PASOS-EDGAR.md` — lo que hay que hacer una sola vez (unos 20 minutos, algo
  más si las cuentas piden verificación).
- `RESTAURAR.md` — cómo se recupera, paso por paso.
- `repo-privado/` — lo que se copia al repositorio **privado**, que es donde
  corre. Aquí es solo la plantilla: no hay ninguna clave ni dirección.
- `pruebas/` — la prueba completa con datos inventados (`correr.sh`).

## Lo que NO está en la copia

- **Los valores del Vault de Supabase** (las claves guardadas dentro de la
  base). Se anota solo el nombre. Tenlas en tu gestor de contraseñas.
- **Los trabajos programados** (cron) sí se guardan, en un archivo aparte, y se
  encienden a mano. A propósito: en un proyecto de prueba llamarían a las
  funciones de verdad.
- **Las funciones (Edge Functions)** y sus secretos. El código está en el
  repositorio de la app; los secretos, en tu gestor de contraseñas.
- **Los ajustes del panel de Supabase**: correo, dominios, proveedores de
  entrada, llaves API.

Los usuarios de la app y sus contraseñas (cifradas) sí vuelven con la base.

## Cuánto cuesta al mes

| Servicio | Costo esperado |
|---|---|
| Backblaze B2 | $0 los primeros 10 GB; después $6.95 por cada 1,000 GB al mes. **Son $0 los primeros dos o tres meses y sube poco a poco hasta unos 30 o 40 centavos al mes** al cumplir el año |
| GitHub (repositorio privado) | $0: usa unos 500 de los 2,000 minutos gratis al mes (cálculo, no medido) |
| healthchecks.io | $0 con 4 avisos (confirma el límite del plan gratis al abrir la cuenta) |
| Supabase | $0 extra mientras quepa en la bajada incluida en tu plan |

**Lo que cuesta guardar 400 días lo escondido.** Backblaze cobra también lo
escondido. Se probó con restic de verdad, 57 semanas de copias inventadas del tamaño de hoy
(base de 90 MB cada 6 horas; archivos de 655 MB que crecen 85 al mes) y la limpieza de cada
semana: al llegar a los 400 días hay entre 51 y 65 GB en total, unos **30 a 40 centavos al
mes**. Con 45 días serían unos 10 GB, casi $0. Lo peor posible, si nada se comprimiera ni se
repitiera, son unos 150 GB: **$1 al mes**. Si la base se hace el doble de grande, cuenta el
doble. Otra consecuencia: algo que se borre de la app puede seguir en las copias, cifrado,
hasta unos dos años.

**Un límite que llegará con los años:** para copiar los archivos, el equipo de GitHub
los baja todos a su disco, que tiene unos 14 GB en total y parte ya viene ocupada. Cuando
no quepan, el trabajo sale en rojo diciendo `no cabe en el disco`, sin perder nada de lo
guardado. Con la cuenta de hoy faltan años; si llega, Claude lo parte por carpetas.

Ojo con la última línea de la tabla: cada día se bajan **todos** los archivos. Si pesan 1 GB, son
unos 30 GB al mes; si pesan 5 GB, unos 150. Mira el consumo ("Egress") en
Supabase el primer mes, y otra vez cuando los archivos se dupliquen. Los
precios son de diciembre de 2026.

## Si roban una llave, ¿qué puede hacer el ladrón?

| Llave | Puede | No puede |
|---|---|---|
| Base (`respaldo`) | **leer toda la base**, y eso es mucho: también las contraseñas cifradas de los usuarios, sus sesiones abiertas, su segundo factor y cualquier clave escrita en una tabla o en un trabajo programado. Con eso puede **intentar entrar a la app como otra persona**. Además, si alguna función con permisos de dueño está abierta a todo el mundo, puede llamarla haciéndose pasar por cualquier usuario, el administrador incluido | escribir directamente en las tablas, crear ni borrar. (Aun así es mucho mejor que usar la contraseña principal, que lo puede todo) |
| Storage de Supabase (S3) | **todo con los archivos vivos: leer, cambiar y borrar.** Supabase no ofrece una de solo lectura | tocar la base ni las copias |
| Backblaze (`respaldo-sin-borrar`) | bajar bultos cifrados, subir basura, **esconder** copias | borrarlas de verdad, cambiar el almacén, leer nada sin la contraseña de restic |
| Contraseña de restic, sola | nada | |
| Contraseña de restic + Backblaze | **leer todas las copias**; esconderlas | borrar de verdad, antes de 400 días, lo que esconda |
| Direcciones de healthchecks.io (`AVISO_`) | fingir que un respaldo corrió bien, para tapar que se paró, o mandar alarmas falsas | leer, cambiar ni borrar nada |
| Tu cuenta de GitHub | todo lo anterior: ahí están las llaves juntas. También **parar el respaldo o cambiar los trabajos para que salgan en verde sin serlo**. Puede esconder las copias viejas y dejar una lista falsa que cuadre: **ningún aviso automático lo descubre**, y a los 400 días lo escondido se borra de verdad | borrar de verdad nada escondido hace menos de 400 días, ni cambiar esa regla (eso solo se hace desde tu cuenta de Backblaze) |
| Tu cuenta de Backblaze (o la llave maestra) | **dejar inservibles todas las copias, también las de hoy.** No puede borrar lo subido en los últimos 30 días, pero una copia nueva se apoya en bultos subidos hace meses (no se repite lo que ya estaba), y esos ya no tienen cerrojo | leer nada sin la contraseña de restic |

Por eso, y contra lo de la última fila no hay otra defensa: **verificación en dos
pasos en GitHub y en Backblaze, y nadie más invitado al repositorio privado.**

### Por qué una llave robada no puede acabar con las copias

1. La llave se crea **sin** el permiso `deleteFiles`. Lo más que logra es
   esconder o tapar un archivo, y lo escondido se guarda 400 días. Es más que los 12
   meses que vive una copia: nada escondido desaparece antes de que le tocara.
2. El almacén nace con cerrojo (Object Lock, modo *compliance*) de 30 días:
   nadie, ni la llave maestra, borra algo subido hace menos de 30 días. Es una
   segunda barrera; la que de verdad protege las copias enteras es la 1.
3. Si alguien vacía el almacén, el siguiente respaldo no empieza de cero
   callado: falla y avisa. Lo mismo si tapa los bultos con basura.
4. Si esconde solo algunas copias, cada respaldo lo descubre al terminar: compara con
   la lista que dejó la última limpieza, y cada copia nueva sabe cuál era la anterior.
   Si esconde también las listas, que falten es la alarma: la limpieza del domingo solo
   sigue sin lista si el dueño marca la casilla de la primera vez.
5. Cada domingo se comprueba que la llave siga sin poder borrar y que Backblaze siga
   guardando 400 días lo escondido.

**Lo que esas alarmas no cubren:** a quien tenga *también* la contraseña de restic, o la
cuenta de GitHub entera. Ese puede hacer que todo parezca en orden. Para eso está el paso
que no depende de ninguna llave: **una vez al mes, comparar la fecha de la copia más vieja
con la que está escrita en papel** (`RESTAURAR.md`, parte B, paso 6). Hay 400 días para
darse cuenta: más de doce oportunidades. Tampoco es perfecto: quien cambie los trabajos en
GitHub puede falsear también esa lista, y por eso ese paso mira además los cambios del
repositorio.
