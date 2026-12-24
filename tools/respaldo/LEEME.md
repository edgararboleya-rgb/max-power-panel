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
escondido. Se probó en una computadora, no en Backblaze, con restic de verdad y copias inventadas
del tamaño de hoy (base de 90 MB cada 6 horas; archivos de 655 MB que crecen 85 al mes). Fueron 57
semanas, pero la limpieza solo contó bien en las primeras 50; las otras 7 se calcularon al mismo
ritmo. Sale que al llegar a los 400 días hay entre 51 y 67 GB en total: unos **30 a 40 centavos al
mes**. Con 45 días serían unos 10 GB, casi $0. Lo peor posible **para la base**, si nada se comprimiera
ni se repitiera, son unos 150 GB: **$1 al mes**. (Los archivos no entran en esa cuenta: uno que no
cambia se guarda una sola vez.) Si la base se hace el doble de grande, cuenta el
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
| Backblaze (`respaldo-sin-borrar`) | bajar bultos cifrados, subir basura, **esconder** copias (casi siempre salta una `ALERTA`; lo que no, está abajo) | borrarlas de verdad, cambiar el almacén, leer nada sin la contraseña de restic |
| Contraseña de restic, sola | nada | |
| Contraseña de restic + Backblaze | **leer todas las copias**; esconderlas y **fabricar copias falsas con fecha vieja**, sin ningún aviso | borrar de verdad, antes de 400 días, lo que esconda |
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
4. Si esconde solo algunas copias, **cada** respaldo y la limpieza miran todas las que se ven, de
   la base y de los archivos, y avisan si:
   - falta alguna de las que nombra la lista de la última limpieza, o la anterior a cualquiera de
     las nuevas (cada copia lleva escrito, firmado, el número de la anterior);
   - la más vieja que se ve no está en esa lista, no dice cuál era la anterior y no es la que tú
     hiciste con la casilla de la primera vez (esa casilla solo cuenta si en el bucket no hay
     nada escondido ni tapado debajo: así no sirve para hacer pasar por nuevo un almacén vaciado);
   - entre una copia y la siguiente hay más de 15 horas en la base o 53 en los archivos. (Es lo que
     pasa si se pierde **una** corrida, 12 y 48 horas, más el retraso normal de GitHub, 3 y 5);
   - en una semana faltan más de 6 de las 28 de la base o más de 2 de las 7 de los archivos;
   - aparece una que estaba escondida mientras corría la última limpieza;
   - la lista de la limpieza no está o tiene más de 16 días.

   La limpieza mira además que la última copia de cada tipo sea reciente, que nada cambie mientras
   ella trabaja y, al terminar, que cada copia de su lista se pueda recorrer entera. Si algo no
   cuadra, no hace lista nueva. Su casilla solo acepta lo que tú mismo puedes ver: un hueco entre
   dos copias que siguen a la vista y que ya dio su `ALERTA`, copias que volvieron, o que la lista
   sea vieja; y solo si debajo, en el bucket, no hay nada escondido ni tapado de después de la
   última lista (un hueco de verdad no deja copias debajo; uno fabricado, sí). Que falten copias,
   que no haya nada antes de una fecha, que no esté la lista o que la última copia sea vieja no lo
   acepta ninguna casilla. Y ningún aviso te pide marcar una.
5. Cada domingo se comprueba que la llave siga sin poder borrar y que Backblaze siga
   guardando 400 días lo escondido.
6. Todo esto se apoya en que Backblaze enseñe lo escondido y deje traerlo. **Con Backblaze de verdad
   no se ha probado:** se prueba el primer día, con tu cuenta, antes de crear nada, y otra vez cada
   tres meses con la contraseña del papel (`PASOS-EDGAR.md`, parte 8). También antes de aceptar
   cualquier casilla. Si no se ve, el trabajo se para y ninguna casilla cuenta.
7. El rescate no se fía de lo que se ve en el bucket: quien tenga la llave puede subir lo que quiera
   con el nombre y las etiquetas que quiera, esconder, tapar y volver a subir copias viejas, también
   justo a la hora del rescate. Se fía de lo que él no puede falsificar: cada archivo del almacén se
   llama como la huella de lo que lleva dentro, y las copias, sus listas y sus índices van firmados
   con la contraseña. Lo que sobra lo aparta, y lo que falta lo busca debajo. En el disco no guarda
   nada sin comprobar: solo hace falta sitio para las copias de verdad y unos 200 MB más.
8. Una casilla tampoco se fía: lo que hay debajo tiene que cuadrar con la lista de copias que el
   trabajo acaba de leer. Esconderlas para esa lectura y enseñarlas un momento después no sirve. Lo
   mismo subido dos veces por un corte de internet no se toma por algo escondido.

### Lo que esas alarmas NO cubren

Todo lo escondido sigue debajo **400 días** desde que se escondió, y se rescata con la parte E de
`RESTAURAR.md`. Si no hubo ningún aviso, con su apartado "Una copia que nadie echó de menos".

**Quien tenga solo la llave de Backblaze** puede, sin que salga ningún aviso:

- **Para siempre: copias sueltas.** Hasta **6 de la base y 2 de los archivos por semana**, todas las
  semanas. La semana se cuenta **de limpieza a limpieza**: juntando las del final de una con las del
  principio de la otra, en siete días seguidos pueden ser **hasta 12 de la base y 4 de los
  archivos**. Entre las que quedan nunca hay más de 15 horas en la base ni más de 53 en los
  archivos: nunca dos seguidas (salvo que hubiera corridas extra a mano o, en la base, que GitHub
  corriera ese día con 3 horas o más de retraso) y nunca un día entero sin ninguna de la base. El
  tope sube un poco si la semana no fue normal: una más por los retrasos de GitHub, por cada corrida
  extra que hicieras a mano y por cada medio día que se retrasara la limpieza; y si corres la
  limpieza a mano, la cuenta empieza otra vez.
- **Lo que quiera, entre un trabajo y el siguiente**: unas 6 horas. Un día si solo tocó los
  archivos: las últimas copias o, en los primeros 16 días de vida del almacén, todas. Hasta el
  domingo si solo escondió las listas en esos primeros 16 días (ahí no falta ninguna copia). Si lo
  vuelve a poner todo justo antes de cada trabajo, puede repetirlo **sin límite**: las copias
  existen, pero no se ven justo cuando las buscas. Si un día la lista (trabajo 6) sale corta y los
  demás en verde, es esto: parte E.
- **Estropear por dentro copias viejas** (sus bultos, no la lista): si los esconde, se nota el
  domingo; si los tapa con basura del mismo tamaño, puede tardar **cuatro domingos**, porque cada
  uno se lee una cuarta parte. Y quien los ponga bien justo antes de cada revisión y los estropee
  después puede alargarlo **sin límite**.
- **Provocar rojos que no dicen `ALERTA`**, poniendo basura un momento. Uno suelto parece un fallo de
  internet, y la copia de ese rato sube sin decir cuál era la anterior. Con eso solo no esconde más
  que lo de arriba: si esconde lo de antes de esa copia, cada trabajo dice `ALERTA`, y ninguna
  casilla lo quita.
- **Llenar el almacén de archivos suyos.** No estorban a los respaldos. Ningún trabajo lo dice, pero
  Backblaze los cobra hasta el tope de almacenamiento que pusiste. Al llegar a él las copias dejan de
  subir, y eso sí sale en rojo. Ese tope no limita las **bajadas** ni las **operaciones**, que también
  puede hacer muchas veces: tienen los suyos, por día. Por eso los topes y sus avisos (`PASOS-EDGAR.md`,
  parte 2). El rescate aparta esos archivos sin que llenen el disco: los comprueba mientras llegan y solo
  guarda los del almacén. Tampoco le sirve cortar un bulto y subir los pedazos, que ya van firmados con
  la contraseña: se conocen por cómo empiezan. Lo que sí
  consigue es hacerlo **más lento y más caro**: para saber que son basura tiene que bajar los que por
  tamaño podrían ser una copia (hasta 10 KB) o un índice (hasta 40 MB). Tu tope limita cuánto pesan,
  no cuántos son. Aquí, sin internet de por medio, 20,000 archivos chicos le costaron 14 segundos, y
  200,000, minuto y medio; por internet será más, y con millones, horas. Va diciendo por dónde va.
- **Volver a poner copias viejas** que la limpieza ya había quitado: no se pierde nada, el
  rescate las aparta y lo dice, y la limpieza siguiente las quita otra vez. (Mientras tanto la lista
  del trabajo 6 enseña de más.) Si vuelve a poner sus índices, esa limpieza sale en rojo.

Y estos avisos pueden salir **una sola vez** por trabajo, aunque las copias sigan escondidas:

- `no hay copias de ... entre el ... y el ... (N horas)` y, en la limpieza, `la copia mas nueva de
  ... es del ..., de hace N horas`, si faltan 6 o menos de la base (un día y medio) o 2 o menos de
  los archivos. Por ejemplo, si devuelve el almacén a como estaba hace un día, avisa el siguiente
  respaldo de la base y nada más;
- `volvieron a verse N copias que estaban escondidas` y `la lista de copias cambio`, si después las
  vuelve a esconder.

Los demás se repiten mientras lo escondido siga escondido (los que da la limpieza, solo los
domingos); si el ladrón lo vuelve a poner, callan. **Por eso una `ALERTA` nunca se deja pasar.**

**Las casillas no le sirven para esconder más.** La del trabajo 3 no acepta un hueco fabricado o
ensanchado escondiendo copias: siguen debajo con su hora, el trabajo lo dice (`para esto la casilla
no sirve (debajo, en el bucket, hay N ...)`) y los avisos siguen. Lo que sí consigue es estorbar:
si escondió o tapó algo desde la última lista (aunque fuera basura de un momento), la casilla
tampoco quita un hueco **de verdad**, y hay que hacer la parte E de `RESTAURAR.md` con ayuda.

**Quien tenga además la contraseña de restic, o la cuenta de GitHub entera,** puede hacer que todo
parezca en orden, sin ningún aviso y sin límite. Para eso está el papel: **una vez al mes, comparar
la copia más vieja, fecha y número, con lo escrito** (`RESTAURAR.md`, parte B, paso 6). Hay 400
días para darse cuenta: más de doce oportunidades. **Tampoco es perfecto:**

- Con la contraseña y la llave de Backblaze se pueden fabricar copias con fecha vieja, sin dejar
  rastro en GitHub. La fecha del papel cuadraría; el **número** no, salvo que lo imite con un
  programa hecho a propósito (son solo 8 letras).
- Si deja la más vieja y falsifica las demás, el papel no lo nota: solo la captura de la lista
  del mes anterior, si la comparas.
- Quien cambie los trabajos en GitHub puede falsear también la lista. Por eso ese paso mira además
  los cambios del repositorio.
