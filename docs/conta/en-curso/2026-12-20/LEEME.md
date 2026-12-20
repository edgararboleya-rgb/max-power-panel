# Trabajo en curso, pausado el 20-dic-2026

Edgar pidió el 20-dic pausar dos trabajos para cuidar el uso de Fable y retomarlos el jueves 24 o el viernes 25-dic. Aquí queda guardado lo que había, para no perderlo ni volver a pagarlo.

**Nada de esta carpeta está terminado ni revisado. No se pega en producción y no se publica.** No trae datos reales.

## Qué hay

| Trabajo | Parche | Se aplica sobre | Diseño o plan | Dónde quedó |
|---|---|---|---|---|
| C-F43, la regla de los gastos sin foto | `cf43-regla-gasto-sin-foto.patch.gz` | `678bef1` | `cf43-diseno.md` (final, ya repasado una vez) | Las tres capas (c3, c6, c17) cambiadas y con pruebas nuevas; faltaban las notas de cabecera, las partes del c6 al día y correr las tres pruebas enteras en una base limpia. `js/conta.js`, `pruebas/conta/pantalla.js` y el arreglo `2026-12-20-gasto-sin-foto.sql`, empezados y sin comprobar. |
| O-F10, el aviso de rendimiento de Supabase | `adv20-aviso-supabase.patch.gz` | `bb7e4bc` | `adv20-plan.md` | Construcción a medias: c14, c15, 17 archivos de pruebas, `pruebas/conta/asesor-lints.sql`, `pruebas/conta/permisos-matriz.sql` y el arreglo `2026-12-20-advisor-rendimiento.sql`. Sin comprobar. |

La lentitud (C-F41, lote 3 de la base) no está aquí: siguió hasta terminar y entra a la rama por su camino normal.

## Cómo retomar

```
git worktree add ../cf43 678bef1 -b cf43
cd ../cf43 && gunzip -c <ruta>/cf43-regla-gasto-sin-foto.patch.gz | git am
```

Igual para el otro, sobre `bb7e4bc`. Después:

1. Leer el diseño o el plan entero antes de tocar nada, y comparar con el parche: no dar por hecho nada que no esté probado.
2. Montar el banco (`bash pruebas/conta/pg17.sh`) y correr primero las pruebas de las capas tocadas.
3. C-F43 toca c6, c17 y `js/conta.js`, igual que el lote 3 de la lentitud: se junta con la rama ya con ese lote dentro.
4. Los dos tocan dinero o permisos: se construyen y se revisan en Fable. Solo los índices y las llaves primarias del aviso de Supabase pueden ir en Opus. Antes de empezar, avisar a Edgar cuánto se cree que gasta.
5. Ningún subagente lee producción ni usa las conexiones de Supabase, Operaciones, QuickBooks, correo o Drive. Eso solo lo hace la sesión principal, en lectura.
6. Al terminar: arreglo para pegar con sus pasos, probado dos veces en copias limpias, y publicar la app solo con el sí de Edgar.

## Dos notas

- En las pruebas nuevas de C-F43 cambié un monto de ejemplo que coincidía con uno real (ahora 283.15). Es solo un literal de las pruebas; si alguna cuenta lo usaba de otra forma, saldrá al correrlas.
- Para Operaciones: el aviso de Supabase junta políticas duplicadas de sus tablas y les cambia el nombre. Antes de pegarlo hay que avisarles. El plan lo detalla en `ops_coordination`.
