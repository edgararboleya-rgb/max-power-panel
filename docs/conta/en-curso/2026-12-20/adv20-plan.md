# Aviso de rendimiento de Supabase: plan (20-dic)

Texto de trabajo, en inglés, tal como lo dejó el diseño. Sirve para retomar sin volver a pagar el diseño.

## item1_initplan

STATUS OF WHAT I FOUND: no worktree $S/adv20/wt existed. The earlier planner left only a tiny database adv20_plan (skeleton tables + draft policies) and drafts in .../adv20/plan/. I re-derived everything independently; none of its files is relied on. I made no commits and did not touch production.

KEY FINDING, VERIFIED AND CORRECTED
1. Lint logic: I downloaded the public splinter source (lints/0003_auth_rls_initplan.sql, main) and reproduced its conditions as SQL (LIKE version, plus a stricter regex variant in case the deployed advisor differs). Run against prod-policies.json and against a bench clone, it flags exactly the advisor's 34 policies (set equality, 34/34). So the reproduction is faithful.
2. Confirmed: the 34 are textual false positives. All already run as InitPlans (EXPLAIN: Filter: ((InitPlan 1).col1 AND ((InitPlan 2).col1 = 'aal2'))). The lint fires only because the text has «select (auth.jwt() ->> …» and not «select auth.jwt()».
3. CORRECTION to the coordinator's proposed text. «(( SELECT auth.jwt() AS jwt) ->> 'aal'::text) = 'aal2'» does silence the lint and is semantically identical, but it is not cost-neutral: it moves the «->> 'aal'» out of the InitPlan, so the jsonb lookup runs once per row. Measured on a 300,000-row scratch table as authenticated/aal2: current text 26-28 ms; coordinator's text 52-75 ms (about +90 ns per row); nested text below 26-35 ms; unwrapped calls 5,430 ms. At payroll scale it is invisible, but it is a slowdown made in the name of a performance lint.
   RECOMMENDED TEXT (nested, keeps today's per-row filter exactly):
   source: (select es_dueno()) and (select ((select auth.jwt()) ->> 'aal')) = 'aal2'
   Postgres deparses it as: (( SELECT es_dueno() AS es_dueno) AND (( SELECT (( SELECT auth.jwt() AS jwt) ->> 'aal'::text)) = 'aal2'::text))
   Semantics: same value for every session (auth.jwt() is STABLE, evaluated once, lazily, only when es_dueno() is true; NULL jwt gives NULL in both forms).
4. Expected speed gain: zero. Production row counts of these tables: nomina_columnas 130, nomina_config 1, every other nomina_* table and subs_tin 0 rows.

EXACT CHANGE (34 policies, ALTER POLICY only: name, command, roles and permissive/restrictive untouched)
A_old = (( SELECT es_dueno() AS es_dueno) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))
A_new = (( SELECT es_dueno() AS es_dueno) AND (( SELECT (( SELECT auth.jwt() AS jwt) ->> 'aal'::text)) = 'aal2'::text))
B_old = (( SELECT es_dueno() AS es_dueno) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text) AND (( SELECT current_setting('mx_subs.tin'::text, true) AS current_setting) = '1'::text))
B_new = (( SELECT es_dueno() AS es_dueno) AND (( SELECT (( SELECT auth.jwt() AS jwt) ->> 'aal'::text)) = 'aal2'::text) AND (( SELECT current_setting('mx_subs.tin'::text, true) AS current_setting) = '1'::text))
Rule: every USING and every WITH CHECK equal to A_old becomes A_new; B_old becomes B_new. All are TO authenticated.
- nomina_archivos: nomina_archivos_dueno_anade (INSERT, WITH CHECK)
- nomina_columnas: _dueno_anade (INSERT, CHECK), _dueno_edita (UPDATE, USING+CHECK), _dueno_quita (DELETE, USING)
- nomina_config: _dueno_anade (INSERT), _dueno_edita (UPDATE)
- nomina_corrida_personas: _dueno_codigo (SELECT, USING), _dueno_anade (INSERT), _dueno_edita (UPDATE)
- nomina_corridas: _dueno_codigo (SELECT), _dueno_anade (INSERT), _dueno_edita (UPDATE)
- nomina_declaraciones: _dueno_anade, _dueno_edita
- nomina_historial: _dueno_anade
- nomina_lineas: _dueno_codigo, _dueno_anade
- nomina_lote_horas: _dueno_anade
- nomina_lotes: _dueno_anade, _dueno_edita
- nomina_pago_partes: _dueno_codigo, _dueno_anade
- nomina_pagos: _dueno_codigo, _dueno_anade, _dueno_edita
- nomina_personas: _dueno_anade, _dueno_edita
- nomina_reparto: _dueno_codigo, _dueno_anade
- nomina_reparto_horas: _dueno_codigo, _dueno_anade, _dueno_edita
- subs_tin: subs_tin_dueno_codigo_marca (ALL, PERMISSIVE, USING+CHECK = B) and subs_tin_solo_asi (ALL, RESTRICTIVE, USING+CHECK = B). Note: this is the one restrictive policy in public; its text changes, it stays restrictive.
(policy names are <tabla><sufijo>; 32 payroll + 2 TIN = 34)

LAYER FILES (otherwise a re-paste brings the lint back)
- /home/user/max-power-panel/docs/conta/c15-nomina.sql line 1773: c_codigo := '(select es_dueno()) and (select ((select auth.jwt()) ->> ''aal'')) = ''aal2'''
- /home/user/max-power-panel/docs/conta/c14-subs.sql lines 1160, 1161, 1163, 1164 (the two subs_tin policies only).
- Do not touch the same expression inside function bodies or the storage.objects policies of c9/c11/c14 (storage is excluded from the lint). No version mark bump needed: the c14/c15 controls and suites read policies with LIKE '%aal2%', '%es_dueno()%', '%mx_subs.tin%', which the new text still satisfies.

WHAT I RAN (scratch clones of t118_prod_base, since dropped)
- After the 34 ALTERs: lint 0003 flags 0 of 338 (both variants); the 34 deparse byte-for-byte to A_new/B_new; cmd/roles/permissive unchanged; no other policy changed.
- fn_nomina_control() and fn_subs_control(2026): output identical before/after.
- c15-pruebas 71/71 and c14-pruebas 48/48 on both a pristine clone and the modified clone, with identical md5 of (n, ok, obtenido).

SCAN OF ALL 338 POLICIES FOR REAL PER-ROW COST (442 expressions)
- Function call, auth.* or current_setting outside a sub-select: none.
- Row columns compared directly: usuario_id, autor_id, dueno, destinatario_id, clase, portal. These are plain comparisons against InitPlan values.
- Sub-selects that read a table: 4, all EXISTS on perfiles keyed by (select auth.uid()): correos «correos_lee_dueno», documento_visitas «documento_visitas_lee_dueno», mensajes «leer mensajes» and «escribir mensajes». None references the outer row; EXPLAIN shows them as InitPlans (once per query).
- Conclusion: no policy in public has a per-row cost worth fixing.
- Outside the dump and the advisor: the storage.objects policies of c9/c11/c14 call public.es_dueno() unwrapped. Not flagged, not in scope, not touched.

ARREGLO SHAPE (style of 2026-12-14-rls-una-vez.sql): temp list of the 34 with antes/después; guard "each is exactly antes or exactly después, same cmd/roles/permissive, else MX000 naming it"; lock_timeout 500 ms; ALTER POLICY; then in the same transaction: deparse equals después, the other policies unchanged (count + md5), the lint query returns 0 rows for these tables, both controls unchanged; «ok: …» rows at the end; second paste says «ya estaba».

## item2_merge

Legend: D = ( SELECT es_dueno() AS es_dueno); A = ( SELECT es_activo() AS es_activo); U = ( SELECT auth.uid() AS uid). Every policy on these 12 tables, before and after, is PERMISSIVE and TO authenticated. There is no restrictive policy on them and no other role is involved.

CURRENT SETS (prod-policies.json; 32 policies; the 14 findings reproduce exactly when I simulate lint 0006 on the dump)
- alcance_puntos: «dueno maneja puntos» ALL using D check D; «equipo agrega puntos» INSERT check A; «equipo palomea puntos» UPDATE using A check A; «leer puntos» SELECT using A
- codigos_partida: «dueno maneja codigos» ALL D/D; «equipo lee codigos» SELECT using true
- decisiones_cliente: «dueno maneja decisiones» ALL D/D; «leer decisiones» SELECT A
- diario: «dueno maneja diario» ALL D/D; «leer diario» SELECT A
- documentos: «docs solo dueno» ALL D/D; «rfis los ven todos» SELECT using (A AND (clase = 'rfi'::text))
- documentos_empresa: «dueno maneja docs empresa» ALL D/D; «equipo lee docs empresa» SELECT A
- fotos: «autor corrige su foto» UPDATE using/check ((autor_id = U) AND A); «dueno cambia fotos» UPDATE D/D; «dueno borra fotos» DELETE D; «leer fotos» SELECT A; «subir mis fotos» INSERT check ((autor_id = U) AND A AND ((portal IS NOT TRUE) OR D))
- horas_tareas: «el dueno corrige horas_tareas» ALL D/D; «leer horas_tareas» SELECT A
- inspecciones: «dueno maneja inspecciones» ALL D/D; «leer inspecciones» SELECT A
- jurisdicciones: «dueno maneja jurisdicciones» ALL D/D; «equipo lee jurisdicciones» SELECT true
- pendientes: «agregar pendientes» INSERT check ((autor_id = U) AND A); «dueno borra pendientes» DELETE D; «dueno resuelve» UPDATE D/D; «equipo maneja pendientes» UPDATE A/A; «leer pendientes» SELECT A
- proyectos: «editar proyectos» ALL D/D; «leer proyectos» SELECT D

NEW SETS (45 policies; exact deparse in $S/adv20/p2/item2-deparse.txt, DDL in .../p2/item2.sql, JSON in .../p2/item2-despues.json)
- alcance_puntos: «leer puntos» SELECT using (D OR A) [altered]; «equipo agrega puntos» INSERT check (D OR A) [altered]; «equipo palomea puntos» UPDATE using (D OR A) check (D OR A) [altered]; «dueno borra puntos» DELETE using D [new]; «dueno maneja puntos» dropped
- codigos_partida: «equipo lee codigos» SELECT true [untouched]; new «dueno agrega codigos» INSERT check D; «dueno cambia codigos» UPDATE D/D; «dueno borra codigos» DELETE D; «dueno maneja codigos» dropped
- decisiones_cliente: «leer decisiones» SELECT (D OR A) [altered]; new «dueno agrega decisiones» INSERT D; «dueno cambia decisiones» UPDATE D/D; «dueno borra decisiones» DELETE D; ALL dropped
- diario: «leer diario» SELECT (D OR A) [altered]; new «dueno agrega diario», «dueno cambia diario», «dueno borra diario»; ALL dropped
- documentos: «rfis los ven todos» SELECT using (D OR (A AND (clase = 'rfi'::text))) [altered]; new «dueno agrega docs», «dueno cambia docs», «dueno borra docs»; «docs solo dueno» dropped
- documentos_empresa: «equipo lee docs empresa» SELECT (D OR A) [altered]; new «dueno agrega docs empresa», «dueno cambia docs empresa», «dueno borra docs empresa»; ALL dropped
- fotos: «autor corrige su foto» UPDATE using and check (D OR ((autor_id = U) AND A)) [altered]; «dueno cambia fotos» dropped; «dueno borra fotos», «leer fotos», «subir mis fotos» untouched
- horas_tareas: «leer horas_tareas» SELECT (D OR A) [altered]; new «dueno agrega horas_tareas», «dueno cambia horas_tareas», «dueno borra horas_tareas»; «el dueno corrige horas_tareas» dropped
- inspecciones: «leer inspecciones» SELECT (D OR A) [altered]; new «dueno agrega inspecciones», «dueno cambia inspecciones», «dueno borra inspecciones»; ALL dropped
- jurisdicciones: «equipo lee jurisdicciones» SELECT true [untouched]; new «dueno agrega jurisdicciones», «dueno cambia jurisdicciones», «dueno borra jurisdicciones»; ALL dropped
- pendientes: «equipo maneja pendientes» UPDATE using (D OR A) check (D OR A) [altered]; «dueno resuelve» dropped; the other three untouched
- proyectos: «editar proyectos» ALL D/D [untouched]; «leer proyectos» dropped (redundant)
Every new «dueno agrega …» is INSERT with check D; «dueno cambia …» is UPDATE with using D and check D (explicit, no fallback); «dueno borra …» is DELETE with using D.
Totals: 11 ALTER POLICY, 25 CREATE POLICY, 12 DROP POLICY; public goes from 338 to 351 policies.

LOGICAL EQUIVALENCE, per table / command / role (authenticated; other roles have no policy before or after)
Postgres ORs the applicable permissive expressions per command; an ALL policy applies to the four commands.
- alcance_puntos: SELECT {D, A} -> (D OR A). INSERT check {D, A} -> (D OR A). UPDATE using {D, A} and check {D, A} -> (D OR A) each. DELETE {D} -> D.
- codigos_partida, jurisdicciones: SELECT {D, true} = D OR true = true for D true, false or null -> true. EXPLAIN shows a bare Seq Scan with no filter and no InitPlan before and after, so es_dueno() is not even evaluated. INSERT {D} -> D; UPDATE using {D} check {D} -> D/D; DELETE {D} -> D.
- decisiones_cliente, diario, documentos_empresa, horas_tareas, inspecciones: SELECT {D, A} -> (D OR A); INSERT/UPDATE/DELETE come only from the ALL policy (D, D/D, D) -> same.
- documentos: SELECT {D, A AND rfi} -> (D OR (A AND rfi)); writes D as above.
- fotos: UPDATE using {autor AND A, D} -> (D OR (autor AND A)); check the same. A row that passes USING through one arm and WITH CHECK through the other is still accepted, because USING and CHECK are each the full OR, as before.
- pendientes: UPDATE using {D, A}, check {D, A} -> (D OR A) each.
- proyectos: SELECT {D, D} = D -> D from the ALL policy alone; the rest is the same untouched policy.
Composite cases (UPDATE/DELETE with WHERE or RETURNING, INSERT … RETURNING, ON CONFLICT DO UPDATE, PostgREST upserts with Prefer: return=representation) are ANDs of these same per-command functions, so they are identical. Three-valued logic is preserved because the new expression is literally the OR of the old arms. Error texts are identical: a failed permissive check never names a policy.
I did not use the fact that es_dueno() implies es_activo(); the OR is written out so equivalence holds whatever the function bodies are.
Mechanical check on the production dump: truth table over (D, A, rfi, autor, portal), 32 combinations x 12 tables x 4 commands x using/check: identical. Lint 0006 simulated on the dump: 14 before, 0 after.

DYNAMIC SMOKE TEST (scratch clone; this is not yet the required proof)
6 personas (owner aal2, owner aal1, active worker, inactive worker, stranger, anon) x 12 tables x SELECT (count + md5 of keys), INSERT with and without RETURNING, UPDATE with and without WHERE/RETURNING, DELETE, upsert, plus per-table variants (other author, portal true, clase rfi or not), each in a savepoint that is rolled back: 924 probes, identical before and after (same md5). Plans before/after have the same shape. Harness draft: .../p2/matriz.sql; results: .../p2/matriz-resultado.csv.
Limit: the bench Operaciones tables are 1-3 column skeletons with synthetic rows. The builder must repeat this on adv20_datos after rebuilding those tables as production has them (see bench_reconcile), with production grants and triggers.

EXPECTED GAIN: zero. Before and after produce the same plan: Filter: ((InitPlan 1).col1 OR (InitPlan 2).col1).

NAMING, and why
- The merged policy keeps the name of the less privileged party («leer puntos», «equipo maneja pendientes», «autor corrige su foto», «rfis los ven todos»). If Operaciones later re-creates or narrows that policy by name, the change lands on the merged policy and fails closed (the owner loses access and notices) instead of silently leaving the team wider than intended.
- The owner's ALL policy becomes «dueno agrega/cambia/borra X», the style Operaciones already uses.
- Cost: some names now understate their content («rfis los ven todos» also carries the owner's read). Add COMMENT ON POLICY on the 11 altered and 25 new ones.
- Alternative (the earlier planner's draft, same expressions): brand-new names for everything. Clearer to read, but an Operaciones «drop if exists + create» of an old name would then add a policy instead of replacing, so a narrowing would silently not take effect. This is the coordinator's call.

ARREGLO SHAPE: guard on the complete policy set of the 12 tables (exactly the 32 «antes» -> apply; exactly the 45 «después» -> «ya estaba»; anything else -> MX000 naming the difference, nothing touched). lock_timeout 500 ms. After, in the same transaction: set equals «después» byte for byte (search_path = public, extensions); the other policies unchanged (count + md5); the lint 0006 query returns 0 rows; owner and one active team member see the same row count and md5 of keys per table as before. Only SELECT probes in production; write probes stay on the bench because Operaciones triggers are unknown. Also deliver a bench-tested inverse script.

## item3_fk_indexes

INPUT CHECK: the 138 advisor findings equal exactly the 138 FKs with cubierto=false in prod-catalogo.json (set equality), all in public.

NAMING RULE: <tabla>_<col1>[_<col2>…]_idx, plain btree, columns in FK order:
create index if not exists <nombre> on public.<tabla> using btree (<cols>);
- Longest name is 49 characters.
- No name collides with any of the 424 existing indexes or 201 tables.
- Full DDL in rank order: $S/adv20/p2/item3.sql; data with stats: .../p2/indices-138.json.

RANK
- T1 = Contabilidad tables (created by docs/conta layers; read by Resumen/Bandeja/Movimientos through fn_banco_control, fn_tablero, the v_* views).
- T2 = tables read by the Operaciones start-up burst behind Hoy and Proyectos (FUENTES in js/db.js and its follow-ups).
- T3 = the rest (estimator, portal, admin).
- Inside each tier: production seq_tup_read descending. f = rows, st = seq_tup_read.
[T1] 1 cobros(contabilizado_en) f=34 st=21466761; 2 cobros(cuenta); 3 cobros(proyecto_id); 4 asiento_lineas(cost_code) f=1769 st=18196668; 5 asientos(afecta_periodo) f=858 st=17756425; 6 banco_casados(reverso_id) f=697 st=8732784; 7 cuentas(padre) f=92 st=7042509; 8 jornal_reparto_horas(reparto_id,n) f=61 st=6874518; 9 mapeo_metodo_pago(cuenta) f=40; 10 conciliacion_partidas(resuelta_en) f=53; 11 conciliacion_partidas(resuelta_por_movimiento); 12 banco_descriptores(cuenta) f=10; 13 estados_mapeo(estado,seccion,linea) f=90; 14 tarjetas(cuenta) f=7; 15 puente_documentos(asiento_id) f=124; 16 jornal_repartos(cuenta) f=9; 17 jornal_repartos(cuenta_sin_obra); 18 jornal_repartos(reverso_id); 19 apertura_mapeo_qb(cuenta) f=65; 20 jornal_reparto_lineas(cuenta) f=32; 21 asistente_uso(usuario_id) f=286; 22 aplicaciones_cobro(contabilizado_en) f=36; 23 aplicaciones_cobro(proyecto_id); 24 conciliaciones(archivo_id) f=4; 25 contador_reglas(cuenta_banco) f=8; 26 mapeo_tipo_proyecto(cuenta) f=3; 27 nomina_columnas(cuenta) f=130; 28 mapeo_categoria_recibo(cuenta) f=27; 29 mapeo_categoria_recibo(cuenta_sin_obra); 30 prestamo_cuotas(asiento_id) f=1; 31 prestamos(cuenta_banco) f=2; 32 prestamos(cuenta); 33 prestamos(cuenta_interes); 34 prestamos(cuenta_largo); 35 puente_cuentas(cuenta); 36 jornal_personas(cuenta) f=2; 37 movimientos_banco_ids(archivo_id) f=1627 st=59162; 38 stripe_config(cuenta_banco); 39 stripe_config(cuenta_comisiones); 40 stripe_config(cuenta_paso); 41 stripe_config(cuenta_puente); 42 proveedores_alias(proveedor_id); 43 notas_credito(contabilizado_en); 44 nomina_lineas(cuenta); 45 jornal_config(cuenta_defecto); 46 jornal_config(cuenta_sin_obra); 47 emision_documentos(asiento_id); 48 nomina_corridas(archivo_id); 49 nomina_corridas(burden_asiento_id); 50 nomina_corridas(burden_reverso_id); 51 nomina_corridas(reverso_id); 52 nomina_pago_partes(cuenta); 53 nomina_reparto(cuenta); 54 nomina_reparto(persona_id); 55 emision_config(cuenta_recargo); 56-62 nomina_config(cuenta_bolsa), (cuenta_burden_admin), (cuenta_burden_obra), (cuenta_cuota), (cuenta_oficial), (cuenta_oficina), (cuenta_sin_obra); 63 cobros_devoluciones(contabilizado_en); 64 wip_ajustes(reverso_auto_id); 65 wip_ajustes(reverso_id); 66 wip_ajustes(sustituye_a); 67 activos_fijos(asiento_alta_id); 68 activos_fijos(baja_asiento_id); 69 activos_fijos(cuenta); 70 prepagados(cuenta_gasto); 71 prepagados(cuenta); 72 prepagados(proyecto_id); 73 prepagados(sustituida_por); 74 stripe_enlaces(reemplaza_a); 75 nomina_pagos(reverso_id); 76 nomina_pagos(traspaso_id); 77 prepagados_amortizaciones(asiento_id); 78 prepagados_amortizaciones(periodo); 79 diferencias(asiento_id); 80 diferencias(cuenta); 81 wip_ajuste_obras(antes_id); 82 wip_ajuste_obras(cuenta_ingreso); 83 wip_ajuste_obras(revision_id); 84 stripe_pagos(cobro_id); 85 stripe_pagos(enlace_id); 86 stripe_payouts(asiento_llegada); 87 stripe_payouts(asiento_salida); 88 stripe_payouts(asiento_vuelta); 89 stripe_payouts(reverso_llegada); 90 stripe_payout_lineas(cuenta); 91 stripe_pago_libro(asiento_id); 92 stripe_pago_libro(devolucion_id); 93 nomina_reparto_horas(persona_id); 94 activos_depreciaciones(asiento_id); 95 emision_envios(pdf_id).
[T2] 96 recibos(autor_id) f=93 st=2457881; 97 eventos(autor_id) f=185; 98 fotos(autor_id) f=239; 99 estimado_items(codigo) f=240 (this FK is NOT VALID; the index is unaffected); 100 estimado_items(estimado_id) (the only FK column the start-up actually filters on: estimado_items?estimado_id=in.(…)); 101 pendientes(autor_id) f=402; 102 pendientes(resuelto_por); 103 documentos(reemplaza_a) f=74; 104 materiales(autor_id) f=94; 105 materiales(comprado_por); 106 trabajos_externos(contabilizado_en) f=8; 107 trabajos_externos(externo_id); 108 trabajos_externos(proveedor_id); 109 estimados(contratista_id) f=29; 110 estimados(escenario); 111 mensajes(autor_id); 112 mensajes(destinatario_id); 113 propuestas(estimado_id) f=15; 114 propuestas(opcion_elegida_id); 115 cobros_pendientes(hito_id); 116 cobros_pendientes(proyecto_id); 117 costos_revision(proyecto_id); 118 gestiones(autor_id); 119 horas_tareas(alcance_punto_id); 120 horas_tareas(codigo); 121 horas_tareas(estimado_item_id).
[T3] 122 ensamble_items(ensamble_id) f=1004; 123 lev_recetas(catalogo_item_id) f=83; 124 alcance_lecturas(usuario_id) f=81; 125 push_suscripciones(usuario_id); 126 alertas_silencio(quien); 127 estimado_ensambles(ensamble_id); 128 estimado_ensambles(estimado_id); 129 correos(contratista_id); 130 propuesta_opciones(documento_id); 131 textos_vistos(texto_legal_id); 132 levantamientos(estimado_id); 133 levantamientos(proyecto_id); 134 cambios_solicitados(documento_id); 135 cambios_solicitados(propuesta_id); 136 cambios_solicitados(proyecto_id); 137 dias_sin_trabajo(usuario_id); 138 precios_observados(proyecto_id).
Counts: T1 95, T2 26, T3 17.

DUPLICATES
- None duplicates an existing index. By the lint's own definition no existing index starts with these columns.
- Four have the column in a non-leading position of another index, so the new index is legitimate: prepagados_amortizaciones.periodo, lev_recetas.catalogo_item_id, textos_vistos.texto_legal_id, dias_sin_trabajo.usuario_id.
- None duplicates perf20: its worktree diff and its perf20_* databases contain no new index.
- Lint 0009 (duplicate index) reproduced on the scratch clone after creation: 0.

THREE THINGS THE COORDINATOR MUST KNOW
1. LEDGER SEAL. Three of the indexes are on tables whose c2 fingerprint includes the index list: #4 asiento_lineas(cost_code), #5 asientos(afecta_periodo), #7 cuentas(padre) (fn_libro_huellas_calcular, type 'tabla', c2-libro.sql around lines 4063-4082). I confirmed on a scratch clone: after creating them, fn_verificar_cadena() control «triggers» turns red («tabla asiento_lineas: se reescribió o cambió de forma…», also asientos and cuentas). Running fn_libro_huellas_sellar('<arreglo>') turns it green again, and c2-pruebas then passes 83/83.
   So the index arreglo must, as 2026-12-03-retencion-cero.sql does: check that the trigger/funcion/tabla fingerprints are all equal before; create; assert the only differences are exactly those three 'tabla' rows; reseal (a name other than 'c2-libro.sql' keeps the es_dueno seal); assert all equal and fn_verificar_cadena green. The c4 and c6 fingerprints have no table/index component.
   Lower-risk alternative: leave those 3 out, which leaves 3 INFO findings.
2. THE ADVISOR WILL RE-LIST THEM. Lint 0005 «unused_index» flags every non-unique index with idx_scan = 0. All 138 start at 0, and on tables of 0-400 rows the planner will keep using sequential scans, so most will stay there. Expect «Unindexed foreign keys» 138 -> 0 and «Unused index» 12 -> up to about 150, both INFO level.
   Edgar asked for all 138; that is the plan, but he should be told this. The arreglo keeps the list as data (tier column) so it can be cut. The only ones on tables above about 150 rows: #4, #5, #6, #21, #37, #98, #99, #100, #101, #102, #122, and #97 (185 rows).
3. SPEED. Expected effect on the screens: none. None of the screen queries filters on these columns except #100, on a 240-row table. The huge seq_tup_read numbers on tiny tables (cobros: 34 rows, 1,046,160 scans) are loops inside the heavy functions, which is perf20's work, not a missing index. The real benefit is only referential checks when a parent row is deleted or its key updated, and future growth.
   Costs: about 1.5-2 MB of disk; a few non-HOT updates (pendientes.resuelto_por, banco_casados.reverso_id, nomina_*.reverso_id); and a small chance of a plan flip in a heavy function, which is why the Contabilidad scenes must be measured before/after on the real-data copy and any index that regresses dropped from the list.

WHAT I MEASURED ON A SCRATCH CLONE (prod-like, empty tables)
- The 104 indexes whose FK exists on the bench, created in one transaction as editor_sql: 65 ms total, 2.4 ms the slowest. The other 34 are on Operaciones tables the bench lacks.
- Planning time of v_banco_bandeja, v_banco_saldos, v_banco_movimientos, v_contador_bandeja, v_jornal_control, v_resultados with and without them: no measurable difference (v_resultados about 18 ms either way).
- Lint 0001 on the bench afterwards: only the 7 FKs that production covers with Operaciones ix_* indexes the bench lacks.

ARREGLO SHAPE
- List as a temp table (tabla, fk, cols, nombre, tier).
- Guards: ledger fingerprints equal before; every table/column exists; any relation already named like one of ours must be exactly that index, else MX000 (IF NOT EXISTS would silently skip a different object).
- lock_timeout about 1500 ms; lock_not_available and deadlock_detected mapped to a «pégalo otra vez» message.
- After: the lint 0001 query returns no row for the 138 FKs, lint 0009 returns none, ledger reseal and green check, «ok:» rows. Second paste: «ya estaba».
- Not CONCURRENTLY: the SQL Editor sends one transaction.

## item4_pk

THE 21 TABLES: 16 pruebas.*_resultado (c2, c3, c4, c6, c8, c9, c10, c11, c12, c13, c14, c15, c16, c17, c18, p1) and 5 public backups (catalogo_items_respaldo_20260916, catalogo_items_respaldo_ced_20260916, catalogo_items_respaldo_20261209, estimado_items_respaldo_20260916, estimados_respaldo_20260916). All get a primary key.

A) BACKUPS: primary key on the existing id.
alter table public.<t> add constraint <t>_pkey primary key (id);
- The longest constraint name is 41 characters.
- Guard per table: id exists, is bigint, has no NULL and no duplicate (else MX000 naming the table), no PK yet (else «ya estaba»).
- No column is added and no row is touched. It sets NOT NULL on id and builds a unique index on 6 to 1,149 rows.
- Lock: ACCESS EXCLUSIVE on a table the app does not read.
- Side note for the coordinator: catalogo_items_respaldo_20261209 has no policy in prod-policies.json. Check read-only whether RLS is enabled there; if it is off and the API roles have grants, that is a security-advisor matter for Operaciones. I change nothing about it.

B) pruebas.*_resultado: a surrogate identity key, not (n) and not (n, corrida).
How the suites use these tables (I read all 18 *-pruebas.sql and tools/partir-pruebas.py):
- The table is created at the END of each suite: create unlogged table if not exists pruebas.cN_resultado (n int, prueba text, esperado text, obtenido text, ok boolean, corrida timestamptz not null default now()). c9, c10, c11, c16 and c17 also run «add column if not exists segundos numeric(8,1)».
- A whole-suite run then does «truncate pruebas.cN_resultado» and «insert into … (n, prueba, esperado, obtenido, ok[, segundos]) select … from _pruebas». All 16 inserts name their columns.
- The pasteable parts replace the truncate with «delete … where n = any('{…}') or n in (select n from _pruebas)». The last test (the «foto», for example 81 in c17) is in every part and is replaced by the last part pasted.
- The source table _pruebas is (n int, prueba text, …) with no key and nullable n. Nothing in the suites enforces one row per n. Several suites write rows through helpers with a parameter n («omitida» rows) and have two code paths per test.
- corrida is now() of the transaction, the same for every row of a run, so (n, corrida) is unique only if n is.
Consequence: a PK on (n) or (n, corrida) holds today (the coordinator saw (n, corrida) unique in c6 and c17), but the first future suite that emits a repeated or NULL n would fail at its very last statement, after minutes of tests, and lose the whole result. That is exactly the «can break a future test run» case.
Chosen key:
alter table pruebas.cN_resultado add column if not exists id bigint generated always as identity primary key;
Tested on the bench (unlogged table, PG 17):
- Works with rows already present, including duplicate n and NULL n.
- Truncate + insert, and the parts' delete + insert, keep working untouched (explicit column lists; the identity fills itself).
- Running the same statement again is a no-op with a NOTICE.
- The sequence and the index are unlogged like the table.
- The reproduced lint 0004 no longer flags it.
- Readers use named columns (c14-robustez.sh, c18-volumen.sh, the README recipes), so the extra column only shows up in «select *».

C) THE TEST FILES MUST CHANGE, one line each (16 files), or a fresh creation comes back without a key.
After «drop schema pruebas cascade» (which the suites' own comment suggests) or on any new base, the suite recreates the table without a PK and the finding returns. Add, right after the create (and after the «segundos» line where there is one) and before the revoke/truncate:
-- (20-dic) la llave que pide el asesor de Supabase: un número de fila propio (n puede repetirse)
alter table pruebas.cN_resultado add column if not exists id bigint generated always as identity primary key;
- The same statement serves both cases: a table already fixed by the arreglo (skipped) and a freshly created one (added).
- Files: /home/user/max-power-panel/docs/conta/{c2,c3,c4,c6,c8,c9,c10,c11,c12,c13,c14,c15,c16,c17,c18,p1}-pruebas.sql. c7-pruebas.sql and s1-pruebas.sql keep no result table.
- tools/partir-pruebas.py needs no change: it only requires one «truncate pruebas.X;» followed by the insert after the last test, and c17 already has an «alter table» in that spot. Verify with «--ver» on c6, c17 and c10, and regenerate the delivered parts next time they go out.
- Old parts or old suites pasted after the arreglo still work.

D) ARREGLO SHAPE (one small file)
- For each of the 16: skip with a note if the table does not exist; «ya estaba» if it has a PK; MX000 if it has a column named id that is not this identity.
- For the 5 backups as in A.
- Ownership check as in the 14-dic arreglo (tables must belong to the pasting role).
- After: the lint 0004 query returns no row for the 21; row counts per table unchanged; «ok:» rows.
- Locks: ACCESS EXCLUSIVE on 21 tables nobody reads during normal use. Adding the identity column rewrites each pruebas table (at most a few hundred rows).

E) BENCH NOTE: production has 16 pruebas tables and PK-less backups; the bench has only pruebas.c17_resultado (some copies c2) and gives 4 backups a PK already. See bench_reconcile.

## bench_reconcile

Reference bench state: template t118_prod_base. I extracted its catalog read-only (.../adv20/p2/cat-t118_prod_base.json, query in .../adv20/p2/cat.sql) and compared with prod-catalogo.json and prod-policies.json. Differences that touch this work, and how to remove them on the adv20_* copies only:

1. POLICIES. All 338 names exist. Two differ in roles: «equipo lee codigos» (codigos_partida) and «equipo lee jurisdicciones» (jurisdicciones) are TO public on the bench and TO authenticated in production. Fix: alter policy … to authenticated. The advisor's single finding per table (role authenticated only) confirms production.

2. THE THREE HELPER FUNCTIONS. md5(prosrc) differs for all three:
   - es_dueno: bench 5e98f25d…, production da040e87…
   - es_activo: bench ff59fbf1…, production 860f5764…
   - fn_mfa_exigir: bench 2db7de48…, production 06c7022b…
   It may be whitespace only, but it must be settled: get pg_get_functiondef of the three from production (read-only) and install them on the adv20 copies. This is bench alignment; nobody edits es_dueno in the repo or in production.

3. OPERACIONES TABLES ARE SKELETONS. The bench replica (perf15/replica-politicas.sql) creates most of them as (id bigint identity primary key) plus the columns policies mention: alcance_puntos, decisiones_cliente, diario, documentos_empresa, horas_tareas, inspecciones, jurisdicciones have 1 column; documentos 2; fotos 3. For a meaningful permission matrix and for the Hoy/Proyectos burst they must have production's columns.
   - Source for columns: /home/user/max-power-panel/pruebas/conta/esquema-columnas-23sep.json (65 Operaciones tables as of 23-sep, already in the repo).
   - Not covered there: horas_tareas, dias_sin_trabajo, costos_revision, catalogo_items_respaldo_20261209, the column materiales.comprado_por, and anything added since. Needs a fresh schema-only dump (see ops_coordination). Fallback: FK column type = referenced key type.
   - Extend with ALTER TABLE ADD COLUMN on the copies (no drops needed), then load synthetic rows at production's counts (tablas[].filas: fotos 239, pendientes 402, eventos 185, documentos 74, estimado_items 240, ensamble_items 1004, …) with varied autor_id, clase and portal values.

4. FOREIGN KEYS. 59 exist only in production (all on Operaciones tables); 34 of them are among the 138 to index. Create them from each fks[].def in prod-catalogo.json once the columns exist. Seven more exist on both sides but are covered only in production: alcances, estimados, hitos, pendientes and trabajos_externos (proyecto_id), materiales.recibo_id, proyectos.contratista_id.

5. INDEXES. 64 exist only in production (ix_*, ux_*, some pkeys). Create each from its idx[].def where the table and columns now exist. This makes lint 0001 on the bench equal the advisor's 138 and makes the name-collision guard meaningful.

6. PRIMARY KEYS THAT DIFFER. 8 tables have a surrogate id PK on the bench and a natural PK in production. Among touched tables: costos_revision (fuente, ref) and alertas_silencio (clave). Rebuild those two per production.

7. TABLES ONLY IN PRODUCTION (11): asistente_trabajos, catalogo_items_respaldo_20261209, dias_sin_trabajo, ia_cambios, ia_revisiones, nto_avisos, obras_cierre, proxima_accion_desde, qb_candado, qb_config, recordatorio_equipo. Needed here: catalogo_items_respaldo_20261209 (item 4) and dias_sin_trabajo (item 3).

8. BACKUPS. The bench has 4 of the 5 as one-column tables WITH a primary key and zero rows; production has full copies with no key (1081 / 1081 / 1149 / 26 / 6 rows). On the copies: drop the bench pkey constraints, remove the identity and NOT NULL from id, add the source tables' columns, create the fifth, load synthetic rows with unique non-null ids, replicate «solo_dueno_lee» on the four that have it.

9. pruebas SCHEMA. Create the 16 tables exactly as the suites do (unlogged; «segundos» on c9, c10, c11, c16, c17) and fill them by running the suites, plus one table seeded with a repeated n and a NULL n to prove the key choice.

10. VIEWS OF THE OPERACIONES BURST. The bench has recibos_equipo only. Missing: proyectos_equipo, alcances_equipo, materiales_equipo, documentos_equipo, v_costos_revision. Need pg_get_viewdef + reloptions + grants from production; without them the worker's Hoy cannot be measured faithfully.

11. GRANTS. Bench ACLs are not production's (for example anon has full rights on codigos_partida, pendientes, proyectos on the bench). Need relacl of the touched tables so the anon and stranger rows of the matrix mean something.

12. TRIGGERS on the 12 policy tables (pg_get_triggerdef) for the write probes; role settings (authenticated statement_timeout 8 s; the bench has jit=off on authenticated and no timeout).

13. DATA. adv20_datos = adaptation of .../scratchpad/t118r-trabajo/armar-datos.sh: clone conc14_rev_datos, perf15/replica-politicas.sql, int2/chain/politicas-hoy.sql, owner editor_sql, conc-14dic 03/05, entrega-14dic 01..10, entrega-18dic 12..15, entrega-18dic/16-PEGAR-reglas-nombre-nuevo.sql, ux_facturas_hito_viva, «grant create on database … to editor_sql» (the suites need it to create schema pruebas; I hit this), then steps 1-12 above. adv20_despues = clone of it + the arreglos, each sent as one message with conc-14dic/rev/unmensaje.py as editor_sql.

ACCEPTANCE BEFORE ANY CHANGE IS TESTED. On adv20_datos, with search_path = public, extensions:
(a) policies of the 28 touched tables equal prod-policies.json on (name, cmd, roles, permissive, qual, with_check);
(b) the reproduced lints give 34 / 14 / 138 / 21, the same objects as advisor-performance.json;
(c) the list of every difference reconciled goes in the README section.
Lint reproductions ready to reuse: .../adv20/p2/lints.sql (0001, 0003 in two variants, 0004, 0006, 0009). 0003 and 0006 are validated against the advisor (34/34 and 14/14).

WHAT I LEFT ON THE BENCH: nothing. I created and dropped my own scratch clones adv20_p2 and adv20_p3 (clones of t118_prod_base; this went beyond read-only inspection, but it was the only way to get Postgres to deparse the new texts and to run the suites), and I dropped the stale adv20_plan left by the interrupted planner. No adv20_* database exists now. Working files are in $S/adv20/p2/.

## screens_and_queries

How a request reaches the base (js/db.js api()/leer()): GET /rest/v1/<ruta> with Range 0-999. PostgREST opens a transaction, sets role authenticated and request.jwt.claims, runs select public.fn_mfa_exigir(), then one statement of the form:
select coalesce(json_agg(t), '[]') from (<select> limit 1000 offset 0) t.
Writes carry Prefer: return=representation, so every INSERT/PATCH/DELETE has RETURNING and needs the SELECT policies too. PATCH and DELETE filter by id.

A) OPERACIONES: Hoy and Proyectos (owner and worker send the same requests)
Both screens paint from memory. The base is hit by DB.cargarTodo() (js/db.js lines 398-458 and 531-575), called at start-up (arrancarApp) and again on every return to Hoy (refrescarInicio): 38 reads at once.
1 select * from perfiles
2 select * from proyectos order by nombre
3 select * from proyectos_equipo order by nombre
4 select * from finanzas_proyecto
5 select * from alcances order by orden
6 select * from alcances_equipo order by orden
7 select * from hitos order by orden
8 select * from facturas order by fecha
9 select * from horas order by fecha
10 select * from eventos order by fecha
11 select * from pendientes order by fecha
12 select * from documentos
13 select * from fotos order by creado
14 select * from inspecciones order by fecha
15 select * from materiales order by creado
16 select * from materiales_equipo order by creado
17 select * from costos_equipo
18 select * from trabajos_externos order by fecha
19 select * from gestiones order by creado
20 select * from recibos order by creado
21 select * from recibos_equipo order by creado
22 select * from alcance_puntos order by orden
23 select * from externos_equipo order by nombre
24 select * from decisiones_cliente order by creado
25 select * from portal_llaves
26 select proyecto_id, cuando from portal_visitas order by cuando desc limit 300
27 select * from documentos_empresa order by orden, id
28 select proyecto_id, titulo from documentos_equipo
29 select * from jurisdicciones order by condado
30 select * from contratistas order by nombre
31 select * from contratista_llaves
32 select documento_id, quien, cuando from documento_visitas order by cuando desc limit 1000
33 select id, proyecto_id, estado, valida_hasta, armado_el, creado from propuestas order by creado desc
34 select proyecto_id, fase, horas from horas_estimadas_fase
35 select id, horas_id, codigo, estimado_item_id, horas, cantidad_hecha, nota from horas_tareas
36 select id, proyecto_id from estimados where proyecto_id is not null order by id desc
37 select * from v_costos_revision
38 select l.asiento_id, l.orden, l.cuenta, l.monto, l.proyecto_id, l.fase, l.co, l.memo, (asientos embedded by asiento_id: numero, fecha_contable, descripcion, tipo, camino, reversa_a, origen_tabla, origen_id) from asiento_lineas l where l.proyecto_id is not null and l.cuenta in ('5100','5200','5300')
Then:
39 select id, estimado_id, codigo, cantidad, unidad from estimado_items where estimado_id in (<estimates of live jobs>)
40 (owner only) select id, proyecto_id, hito_id, motivo, detalle, creado from cobros_pendientes where resuelto is false and motivo in (<5 texts>) order by creado desc limit 100
Around it: POST rpc/fn_estuve (writes), rpc/es_activo, and the chat: perfiles (own row: id, activo, en_grupo), mensajes order by creado, chat_lecturas where usuario_id = <uid>.
What matters for this work:
- 10 of the 12 merged-policy tables are in this burst: proyectos, pendientes, documentos, fotos, inspecciones, alcance_puntos, decisiones_cliente, documentos_empresa, jurisdicciones, horas_tareas. codigos_partida and diario are not.
- Every read is a whole-table read with an ORDER BY. None filters on an FK column except #39, so FK indexes cannot speed these screens.
- Worker: the same 38. Several come back empty by RLS (proyectos, finanzas, hitos, facturas, materiales, recibos, costos, contratistas, llaves…) and the *_equipo views supply the rest.
- A partial reload after an action (recargar(id, que), GRUPOS_RECARGA in js/app.js about lines 430-458) re-reads 1 to 6 of the same sources.

B) CONTABILIDAD (owner with aal2 only; js/conta.js; perf20 already keeps one SQL file per route in .../scratchpad/perf20-trabajo/q/ and the scene driver rafaga.py; I checked them against conta.js)
RESUMEN (pintarResumen, line 579):
- rpc fn_jornal_solo('{"corrio":"pantalla"}') (VOLATILE, writes)
- rpc fn_banco_control('hoy', array['v_banco_saldos','v_banco_bandeja','v_conciliacion','v_banco_movimientos']) (VOLATILE)
- select * from v_banco_saldos order by tipo, cuenta
- rpc fn_tablero in two halves (STABLE): {"tarjetas":["cobros","resultados","gastos","caja","facturas","ventas","por_cobrar","por_pagar","prestamos"]} and {"tarjetas":["acciones","bancos","conexiones","cobros_en_linea","use_tax","obras","nomina","cobertura"]}
- select * from v_plaid_conexiones order by creado_el
- select * from v_stripe_estado; select * from v_stripe_control order by orden
- select * from v_contador_control order by orden
- select * from v_ronda_ultima order by periodo, orden
- select * from v_jornal_pendientes; select * from v_jornal_control order by orden; select * from v_margen_control order by orden; select movimiento_id, monto from v_jornal_cheques
BANDEJA (pintarBandeja, line 3137):
- rpc fn_jornal_solo and rpc fn_bandeja_solo (VOLATILE, write)
- rpc fn_banco_control('hoy', array['v_banco_bandeja'])
- select * from v_banco_bandeja order by alarma desc, fecha, movimiento_id
- v_banco_saldos; select codigo, nombre, tipo, regla_obra from cuentas where imputable and activa order by codigo; select id, nombre, estado from proyectos order by nombre; v_stripe_estado
- select po, estado_pantalla, monto, llegada, fuera_motivo from v_stripe_payouts where estado_pantalla in ('asentado','fuera')
- v_contador_estado; select * from v_contador_bandeja order by creado_el; v_contador_control; select codigo, nombre, tipo, regla_obra from v_contador_cuentas order by codigo
- select * from v_jornal_pendientes order by fecha, movimiento_id; select * from jornal_config; v_jornal_control; rpc fn_jornal_ia() (STABLE)
- select * from v_jornal_cheques order by fecha, movimiento_id; select * from v_jornal_personas order by nombre; select movimiento_id from jornal_pagos where no_cuadrilla is true; select * from v_jornal_repartos where origen = 'solo' and estado = 'aplicado' and creado_el >= now() - interval '14 days' order by creado_el desc
- rpc fn_bandeja_leer('{}') (STABLE; repeated with {"ids":[…]} for what is still missing); select movimiento_id, estado, texto, opciones, clase_probable from v_nomina_cargos where estado = 'pendiente'
MOVIMIENTOS (pintarMovimientos, line 8105):
- rpc fn_banco_control('hoy', array['v_banco_movimientos']); v_banco_saldos; v_stripe_estado
- select movimiento_id, fecha, monto, descripcion, memo, cheque, tipo_banco, estado, estado_motivo, casado_clase, casado_regla, casado_auto, asiento_numero, papel_tabla, papel_id, archivo, propuesta_motivo from v_banco_movimientos where cuenta = <cuenta> [and estado = <estado>] order by fecha desc, movimiento_id limit 300

VOLATILITY (checked on the bench catalog, which is built from the layer files)
- VOLATILE: fn_banco_control, fn_estados_control, fn_jornal_solo, fn_bandeja_solo, fn_mfa_exigir (labelled volatile, reads only), fn_estuve.
- STABLE: fn_tablero, fn_bandeja_leer, fn_jornal_ia, fn_verificar_cadena, fn_nomina_control, fn_subs_control, fn_contador_control, fn_margen_control, fn_stripe_control, es_dueno, es_activo.
- None of the views above depends on a VOLATILE public function (dependency walk over the 23 views).

WHICH ARE THE SLOW ONES: Contabilidad Resumen and Bandeja (the 8 s cut-offs come from fn_banco_control, fn_tablero, v_margen_control, the v_jornal_* set), then Movimientos; in Operaciones, the 38-read burst behind Hoy/Proyectos, which is many small reads at once on 2 shared cores rather than any single slow query. None of the four advisor items is on the hot path of any of them.

## measurement_method

GOAL: show the real effect, which I expect to be zero within noise for policies and keys, and near zero (either direction) for indexes.

BENCH (builder)
Databases: adv20_datos (before; real movements + reconciled Operaciones objects, see bench_reconcile) and adv20_despues (a clone + the arreglos, each pasted as one message as editor_sql). Keep adv20_datos for the reviewer.
Session, as PostgREST does it (same header as .../scratchpad/perf20-trabajo/sesion.sh):
begin; set_config('request.jwt.claims', {"sub":<persona>,"role":"authenticated","aal":"aal2" or "aal1"}, true); set_config('request.jwt.claim.sub', …, true); set local role authenticated; set local statement_timeout = '8s'; select public.fn_mfa_exigir(); <the read>; commit.
Routines that write go inside a savepoint that is rolled back. Backends pinned to 2 CPUs with taskset.
1. IDLE, per read. Every read in screens_and_queries, as owner and (for Operaciones) as worker: 3 fresh connections x (1 cold + 5 warm) = 15 warm runs. Report the median of the warm runs, the cold median, wall time and backend CPU time (/proc/<pid>/schedstat), as perf20's medir.sh does. Record length and md5 of each payload; they must be identical before and after.
2. BURST, as the screen sends it.
   - Operaciones: the 38 reads of cargarTodo released together into a pool of 10 warm connections, then #39 and #40. Record time until the last one finishes and the slowest single read; at least 15 bursts; owner and worker.
   - Contabilidad: perf20's rafaga.py scenes resumen, bandeja, edgar (at most 4 reads in flight, as conta.js does), plus a movimientos scene to add.
   - Run each also with the CPU throttle (--lento) to approximate the Micro, and count reads that exceed 8 s.
3. ORDER. Alternate before / after / before / after on the same machine; report medians and min-max. Declare «no change» when the difference is inside the spread. Do not run while perf20 is measuring.
4. THE PASTE ITSELF. For each arreglo on adv20_datos: wall time, and what it holds locked (pg_locks sampled from a second session) while a burst runs against it. Confirm that a blocked paste stops with the «pégalo otra vez» message and leaves nothing behind.
5. TABLE IN THE README, by screen and persona: before, after, difference, verdict. Say plainly where the answer is «igual».
Evidence I already have on a clone without real data: identical plans before/after the policy merge; no planning-time change from 104 new indexes; per-row cost of the three candidate payroll texts (see item1).

PRODUCTION, READ-ONLY SCRIPT (coordinator runs it before and after)
Draft, already run as one pasted message as editor_sql on the bench: $S/adv20/p2/medir-solo-lectura.sql. To become pruebas/conta/medir-pantallas.sql in the repo.
- One message = one transaction, opened with «set local transaction_read_only = on», so the base itself rejects any write (25006).
- Personas are taken at run time from perfiles (first active owner; first active non-owner). No uid is written in the file. Optional override variables stay null in the repo.
- One DO block: for each read, set the claims, execute 'set local role authenticated', run «select coalesce(json_agg(t), '[]')::text from (select * from (<read>) x limit 1000) t» N = 15 times timed with clock_timestamp(), execute 'reset role'.
- Results are collected in a transaction-local setting and returned by one final SELECT: pantalla, persona, lectura, vueltas, mediana_ms, min_ms, max_ms, bytes, md5, nota. Only lengths and hashes leave the base, never row content.
- Only tables, views and STABLE/IMMUTABLE functions. Each function is looked up in pg_proc at run time, and anything not 's'/'i' is skipped with «omitida: … es VOLATILE». On the bench it skipped fn_banco_control and ran fn_tablero and fn_bandeja_leer. So in production it never calls fn_banco_control, fn_estados_control, fn_jornal_solo, fn_bandeja_solo, fn_estuve or fn_mfa_exigir. Their cost is measured on the bench only; say so next to the numbers.
- Budget so it cannot hang the small server: at most about 12 s per read (minimum 3 runs) and 60 s per paste; what does not fit is reported as «sin medir». Run it by section (ops, resumen, bandeja, movimientos) with the app quiet.
- Movimientos takes the first visible account from v_banco_saldos at run time.
- If the running role cannot «set role authenticated» (for example a read-only MCP role), the script must say so and measure without RLS rather than fail. The 14-dic arreglo used the same pg_has_role guard.
- Before/after comparison: same reads, same day part, app quiet. The md5 column doubles as proof that every read returns the same bytes after the change; a read whose data moved in between shows a different md5 and is excluded from that claim.
What it cannot show: the real request path (network, PostgREST, the MFA guard) and the volatile controls, which are the slow part of Resumen and Bandeja. For those, the bench bursts are the evidence, plus Edgar's own before/after impression of the screens.

## ops_coordination

NOTE FOR OPERACIONES (text ready to hand over; goes with the policy arreglo and in PENDIENTES)

«El 20-dic, para quitar los 14 avisos "varias policies permisivas" del asesor de Supabase, se juntaron policies de 12 tablas de Operaciones. NADIE puede hacer nada distinto de lo que podía: dueño y equipo leen, agregan, cambian y borran exactamente lo mismo (comprobado tabla por tabla y con una matriz de permisos antes y después en una copia). La app no cambia. Lo que cambia son los NOMBRES:
- Ya no existen (se borraron): "dueno maneja puntos", "dueno maneja codigos", "dueno maneja decisiones", "dueno maneja diario", "docs solo dueno", "dueno maneja docs empresa", "el dueno corrige horas_tareas", "dueno maneja inspecciones", "dueno maneja jurisdicciones", "dueno cambia fotos", "dueno resuelve", "leer proyectos".
- Nuevas (el dueño, una por acción): "dueno borra puntos"; y "dueno agrega / dueno cambia / dueno borra" + codigos, decisiones, diario, docs, docs empresa, horas_tareas, inspecciones, jurisdicciones.
- Con el mismo nombre pero ahora también llevan al dueño dentro ("(select es_dueno()) or …"): "leer puntos", "equipo agrega puntos", "equipo palomea puntos", "leer decisiones", "leer diario", "rfis los ven todos", "equipo lee docs empresa", "leer horas_tareas", "leer inspecciones", "autor corrige su foto", "equipo maneja pendientes".
- Sin tocar: "equipo lee codigos", "equipo lee jurisdicciones", "editar proyectos", y las demás de fotos y pendientes.
Qué pedimos:
1. En sus archivos SQL, cambiar la definición de esas policies por las nuevas, para que volver a pegar un archivo viejo no las duplique (no rompería nada, pero volverían los avisos).
2. OJO al cambiar una de las once que conservan el nombre: ahora el dueño entra por ESA misma policy. Si se le añade una condición o se borra, el dueño también queda limitado; hay que conservar el "(select es_dueno()) or …".
3. Seguir escribiendo las llamadas como (select es_dueno()), (select es_activo()), (select auth.uid()).
4. Una policy por tabla, acción y rol; nada de "for all" junto a otra de la misma tabla.
5. El arreglo del 14-dic (2026-12-14-rls-una-vez.sql) ya no se vuelve a pegar: pararía sin tocar nada porque busca los nombres viejos.
Además, el mismo día: 138 índices nuevos sobre columnas con llave foránea (34 en tablas de Operaciones; nombre <tabla>_<columna>_idx) y llave primaria (id) en las 5 tablas *_respaldo_* del estimador. No cambia ningún dato.»

READ-ONLY, SCHEMA-ONLY THINGS THE COORDINATOR MUST FETCH FROM PRODUCTION FOR THE BUILDER (no business rows)
1. pg_get_functiondef of public.es_dueno(), public.es_activo(), public.fn_mfa_exigir(). The bench md5 differs for all three.
2. information_schema.columns (table, column, type, nullable, default, identity) for the tables touched by items 2, 3, 4. At minimum the gaps of the repo's 23-sep dump: horas_tareas, dias_sin_trabajo, costos_revision, catalogo_items_respaldo_20261209, materiales. Better: all 45 tables listed by my comparison (alcance_lecturas … textos_vistos).
3. For the 12 policy tables, the 5 backups, the 16 pruebas tables and nomina_*/subs_tin: relowner, relacl, relrowsecurity, relforcerowsecurity, relpersistence. In particular whether catalogo_items_respaldo_20261209 has RLS enabled (it has no policy).
4. pg_get_viewdef + reloptions + grants of proyectos_equipo, alcances_equipo, materiales_equipo, documentos_equipo, recibos_equipo, v_costos_revision.
5. pg_get_triggerdef of the triggers on the 12 policy tables.
6. pruebas schema: for each of the 16, columns, row count, count(distinct n), count of null n, whether a column id already exists.
7. rolconfig of authenticated, authenticator, anon; whether the SQL-Editor role is a member of authenticated.
8. Volatility of the functions the measuring script calls, to confirm the bench: select proname, provolatile from pg_proc where proname in ('fn_tablero','fn_bandeja_leer','fn_jornal_ia').
9. Right before delivery: the advisor again and pg_policies of the 28 touched tables, to confirm nothing moved since the 20-dic snapshot. The guards stop if it did, but better to know.

DECISIONS FOR THE COORDINATOR / EDGAR
a. Payroll text: nested form (my recommendation, per-row work unchanged) or the simpler «(select auth.jwt()) ->> 'aal'» (slightly more work per row, simpler to read).
b. Indexes: all 138 as Edgar asked, knowing the advisor will list most as «Unused index» (INFO) afterwards; or only the dozen on tables above about 150 rows. And whether to include the 3 on ledger tables (needs the ledger reseal inside the arreglo) or leave those 3 findings.
c. Policy names: my scheme (team's name kept for the merged policy, «dueno agrega/cambia/borra X» for the owner) or all-new names.
d. Number of pastes. I recommend four small independent arreglos so one cannot block another and the Operaciones one can wait for their acknowledgement:
   - 2026-12-20-asesor-nomina-tin.sql (item 1)
   - 2026-12-20-asesor-policies-operaciones.sql (item 2)
   - 2026-12-20-asesor-indices-fk.sql (item 3 + ledger reseal)
   - 2026-12-20-asesor-llaves.sql (item 4)
   Items 1 and 4 can be joined if fewer pastes matter more.
e. Item 2 should not be pasted before Operaciones has the note.
f. The sixth advisor item («Auth DB connection strategy is not percentage», INFO) is a dashboard setting, not SQL. It is the only one that actually relates to «before upgrading the server»: without it, a bigger instance does not give the Auth server more connections. Not part of the four; mention it to Edgar.

FILES THE BUILDER WILL TOUCH (worktree .../adv20/wt, branch adv20; none of the vetoed files; no app file)
- docs/conta/arreglos/: the four files above, an inverse script for item 2, and a three-line header note in 2026-12-14-rls-una-vez.sql.
- docs/conta/c15-nomina.sql (line 1773) and docs/conta/c14-subs.sql (lines 1160-1164).
- The 16 docs/conta/*-pruebas.sql (one line each).
- pruebas/conta/: lint reproductions, permission-matrix harness, read-only measuring script, Operaciones replica for the bench, policy statements in 01-replica-esquema.sql; pruebas/seguridad/01-replica-extra.sql (documentos policies); a README section with every reconciled difference and the before/after tables.
- Suites to run before/after on the copies: at least c2, c3, c4, c6, c13, c14, c15, c17 and pruebas/seguridad e37. On a scratch clone I already saw c2 83/83, c14 48/48, c15 71/71 with all changes applied.

## perf20_overlap

Read-only inspection of $S/perf20 (branch perf20, HEAD 678bef1), its working folders perf20-trabajo and perf20-f, and its databases. Nothing of perf20 was modified.

INDEXES
- No overlap today. The perf20 worktree has uncommitted changes in docs/conta/c6-banco.sql, c6-banco-parte2.sql, c6-banco-parte3.sql and c6-pruebas.sql (622 insertions, 178 deletions). The diff contains no CREATE/DROP INDEX, no policy statement, no PRIMARY KEY, and nothing about pruebas.*_resultado.
- The index lists of perf20_bd_c4, perf20_datos, perf20_prod, perf20_vol, perf20_x1, perf20_x2 are identical to t118_prod_base (364 each).
- Their working folders mention only indexes the layers already create.
- perf20 is still in progress (other hot spots pending), so before delivery re-run the same comparison and the duplicate-index lint on a copy with both arreglos applied.

FILES BOTH BRANCHES TOUCH
- docs/conta/c6-pruebas.sql: perf20 adds tests (+112 lines); this work adds one line in the closing section, after the create of pruebas.c6_resultado. Different hunks; a merge conflict is possible only if perf20 also edits that closing block.
- pruebas/conta/README.md: both add a section.
- This work does not touch c6-banco.sql or its parts, conta.js, or any function.

LEDGER SEAL
- Both arreglos reseal fn_libro_huellas: perf20 because it changes c6 functions that c2 watches, this one because of the 3 ledger-table indexes. Each must check «all fingerprints equal» before sealing, so they can be pasted in either order.
- If either is pasted over a base where the other failed halfway, there is nothing to worry about: each is one transaction.
- perf20 also reseals fn_banco_huellas; this work does not affect it (no table/index component, and no policy of a bank table is touched).

MEASUREMENT
- perf20 already has what is needed for Contabilidad: per-route SQL (perf20-trabajo/q/*.sql), the PostgREST-like session header (sesion.sh), per-route timing with CPU time (medir.sh) and screen bursts with a 10-connection pool, a 4-read cap and CPU throttle (rafaga.py; scenes resumen, bandeja, edgar). Copy them into the adv20 working folder rather than running them in place, and add a movimientos scene and the Operaciones 38-read burst.
- Do not measure on perf20_* databases or while perf20 is running its own bursts; the bench CPUs are shared.

EXPECTATION TO STATE TO EDGAR: the speed he is waiting for comes from perf20 (fn_banco_control, fn_tablero, v_margen_control and the like). This work clears advisor findings and should leave every screen as fast as it was. The before/after table should be read as «nothing got slower», not as a speed-up.

## risks

1. LEDGER CONTROL GOES RED IF THE SEAL IS FORGOTTEN (confirmed on a clone). Indexes on asientos, asiento_lineas and cuentas change the c2 table fingerprints; fn_verificar_cadena «triggers» turns red until fn_libro_huellas_sellar runs. Mitigation: the index arreglo checks green before, asserts that exactly those three 'tabla' rows changed, reseals, checks green after. Or leave those 3 indexes out.

2. THE ADVISOR TRADES ONE LIST FOR ANOTHER. Up to 138 new «Unused index» INFO findings replace the 138 «Unindexed foreign keys». Tell Edgar before, or he will think the fix failed.

3. NO SPEED GAIN, AND ONE WAY TO LOSE A LITTLE.
   - Policies: zero by construction (same plans).
   - The simple payroll rewrite the coordinator proposed costs about 90 ns per row more than today (measured); the nested text avoids it.
   - Indexes: no screen query can use them; the only real performance risk is a plan flip inside a heavy function. Mitigation: before/after bursts of Resumen/Bandeja on the real-data copy; drop any index that regresses.
   - Minor: non-HOT updates on a few columns that get updated (pendientes.resuelto_por, banco_casados.reverso_id, nomina_*.reverso_id).

4. LOCKS DURING THE PASTE.
   - ALTER/CREATE/DROP POLICY and ADD PRIMARY KEY / ADD COLUMN take ACCESS EXCLUSIVE on the table. CREATE INDEX takes SHARE (reads continue, writes wait). All locks are held until the transaction commits.
   - With the app in use, a start-up burst reads 10 of the 12 policy tables, so a collision is likely. Mitigation: lock_timeout (500 ms for policies and keys; about 1.5 s for indexes so a running autovacuum can step aside), abort with a plain «pégalo otra vez en un minuto» message, nothing applied; paste with the app closed.
   - Four separate pastes keep each lock set small.
   - Not CONCURRENTLY: the SQL Editor sends one transaction.

5. SIZE AND TIMEOUTS. Each arreglo is far below the 480 KB limit (I estimate 10-60 KB each). The work is seconds: 104 index builds took 65 ms on the bench with empty tables; the Micro will be slower but the tables have at most about 1,800 rows. The in-transaction checks (policy md5, lint queries, per-table counts as two personas) are the longer part; keep them to counts and hashes. PostgREST reloads its schema cache after DDL; requests keep being served meanwhile.

6. POLICY NAMES OPERACIONES MAY RELY ON.
   - Their SQL sources are not in this repo, so I could not check how they recreate policies.
   - 12 names disappear and 25 appear; 11 keep their name but now carry the owner's arm.
   - A re-paste of an old Operaciones file can bring duplicates back (harmless to permissions, the findings return). A later edit of one of the 11 kept names narrows the owner too. Hence the note, policy comments, and item 2 waiting for their acknowledgement.
   - 2026-12-14-rls-una-vez.sql can no longer be re-pasted (it stops with MX000 without touching anything).
   - The bench replicas (pruebas/conta/01-replica-esquema.sql, pruebas/seguridad/01-replica-extra.sql, scratchpad replica scripts) describe the old set and must be updated with the same commit.

7. PROOF STILL OWED. My permission matrix (924 probes, identical) ran on skeleton tables with synthetic rows and bench grants. The logical proof and the truth table are complete. The dynamic proof on the real-data copy with production-shaped tables, grants and triggers is the builder's, and it depends on the schema-only dumps listed in ops_coordination. If those dumps are not provided, the fallback (types inferred from referenced keys) weakens the «bench matches production» claim; say so in the report.

8. BENCH IS NOT PRODUCTION IN MORE WAYS THAN EXPECTED. 2 policies with different roles; the three helper functions with different md5; 59 FKs, 64 indexes and 11 tables missing; backups keyed on the bench but not in production; only 1 of 16 pruebas tables. Any test run before reconciling these proves less than it seems. In particular the lint counts on an unreconciled bench are 111 / 1, not 138 / 21.

9. LAYER RE-PASTES. If c15-nomina.sql or c14-subs.sql is not updated, the next re-paste of either recreates the old text and the 34 findings return. A suite pasted in an old version after someone drops schema pruebas recreates key-less result tables (INFO findings return until the new suite version is pasted).

10. SILENT SKIPS. «create index if not exists» skips if any relation has that name, whatever it is. The guard must compare definitions, and the post-check must be «the lint's own query returns nothing», not «the statements ran».

11. STATE DRIFT SINCE THE SNAPSHOT. The plan is built on the 20-dic dumps. Operaciones or another arreglo (perf20, CF43, QB21 are in flight) may change objects before the paste. Every arreglo is guarded on exact current state and stops untouched if it differs; expect to regenerate lists rather than loosen guards.

12. RESTRICTIVE POLICY. subs_tin_solo_asi is restrictive and its text changes (same meaning). The arreglo must assert it is still restrictive afterwards, and the c14 control «al TIN le falta su candado restrictivo» must stay green (it did on the clone).

13. PRODUCTION MEASURING SCRIPT. Read-only by construction (read-only transaction, volatile functions skipped at run time). Still, fn_tablero and fn_bandeja_leer are heavy on the Micro; 15 runs each could occupy the server for a minute. Mitigation: per-read and per-paste time budgets, run by section, app quiet.

14. OUT OF SCOPE BUT SEEN. catalogo_items_respaldo_20261209 has no policy at all (check whether RLS is on). The storage.objects policies of c9/c11/c14 call es_dueno() unwrapped (not flagged, storage is excluded from the lint). Neither is changed here.

15. WHAT I DID BEYOND «READ-ONLY». I created and dropped two scratch clones in the adv20_ namespace and dropped the interrupted planner's adv20_plan. Nothing else on the bench changed; no file in the repo or in perf20 was written; production was not contacted.
