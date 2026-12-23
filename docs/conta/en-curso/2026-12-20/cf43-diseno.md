# C-F43, la regla de los gastos sin foto: diseño final (20-dic)

Texto de trabajo, en inglés, tal como lo dejó el diseño. Sirve para retomar sin volver a pagar el diseño.

## design

VERDICT ON THE DRAFT. Its backbone is right and stays: (1) the charge is booked on the bank side, (2) the link is sealed inside that bank asiento (procedencia.recibos_sin_foto) and c3 reads it from the ledger, (3) c3 never books a linked receipt, (4) the Bandeja routine registers the unique exact case by itself. Three things in it are wrong or unsafe and change: where the entry is posted, where the candidates are computed, and its scope. Nothing is implemented; this is the design only.

1. THE DOOR IS fn_banco_clasificar, not a new branch in fn_banco_casar_con.
The entry is a classification (casado 'clasificado', bank line + expense line). fn_banco_clasificar already carries every guard a classification needs: fn_banco_tomar, the lender lock, the refresh of a stale proposal, «primero casar» (a free ledger line of that amount), the ticket of another total, the instalment already registered, the apertura checks, the other-side checks, the supplier-payment check. A parallel path in casar_con would have to copy them and would drift. Change: one line of p_lineas may carry "recibo": N (and "exacto": true). When it does:
- only a charge (monto < 0), exactly one line, no monto/tercero/factura_id on it;
- c3 must be at the new mark and fn_puente_recibo_en_banco must exist, otherwise MX008 «pega antes el c3 de hoy» (with an old c3 the photo would book a second expense);
- after fn_banco_tomar: lock the receipt row FOR UPDATE and take fn_puente_recibo_candados(N), BEFORE anything is posted. That is the same order c3's own path uses (receipt row, then the ledger chain), so a photo being uploaded at the same moment waits instead of deadlocking;
- validate at that moment with fn_banco_sin_foto(m.id) (point 2): N must be a strict candidate. cuenta, proyecto_id and co are taken from the receipt; if the caller sent others, MX008. With "exacto" it must also be `unico`, else MX008 («ya no es el único: míralo en su tarjeta»);
- the existing guards run unchanged except the waiting-ticket check (v_bdj): it ignores N and waiting tickets of another total, and still refuses, without motivo, when another waiting ticket has the same exact amount. New in the same check: without a "recibo" line, a strict sin_foto candidate blocks (today's MX008 text) even when c3's puente_documentos row is stale;
- post through the existing fn_banco_asiento_edgar: bank line, then Dr the receipt's category account with proyecto_id and co (job in the memo when the account's regla_obra is 'prohibida', as c3 does), memo «Gasto de Operaciones sin foto · recibo N · proveedor · nota(80)». Date = bank date through fn_puente_fecha (closed month → first day of the open one, as every classification);
- procedencia gets recibos_sin_foto: [{recibo: N (JSON number), orden: 2, monto, documento: {total, fecha, proyecto_id, co, categoria, proveedor, ultimos4, metodo_pago}}];
- casado with fn_banco_casar_lineas, clase 'clasificado' (so «llegó su ticket», cuadres 51/57/59 and c17's «Llegó su recibo» keep working);
- last: fn_puente_recibo(N, 'banco'), so c3 says no_aplica 'en_banco' in the same transaction. If that fails, everything rolls back.

2. THE RULE LIVES ONCE, in a new c6 function fn_banco_sin_foto(p_movimiento uuid default null).
plpgsql, STABLE, NOT security definer; revoked from public, anon and service_role and granted to authenticated. It uses only tables, built-ins, fn_fecha_miami and es_dueno. Reason (verified on the bench): c17 is entirely invoker and runs as `authenticated`, which cannot execute c3/c6 internals (fn_banco_ventana, fn_puente_ultimos4, fn_banco_tipo_cuenta, fn_puente_corte, fn_banco_version, fn_puente_version are all refused). RLS already limits every table it reads to the owner. The door (definer) and c17 (invoker) call the same function, so there is one implementation.
- With a movement: {estrictos: [{recibo, fecha, total, proyecto_id, obra, co, cuenta, confirmada, nota, proveedor, por_tarjeta, nombra}], unico, por, cerca: [{recibo, por, …}]}.
- With null: one row per pending charge that has strict candidates (set-based; used by the routine and by the arreglo's dry run).

3. NOTHING IS STORED IN c6's PROPOSAL. fn_banco_proponer, fn_banco_proponer_base, the motor (fn_banco_casar_interno), fn_banco_casar_con and fn_banco_control are not touched; the motive stays 'ticket_en_bandeja' (the motor already gives it to all 18 charges of the copy). The draft stored `unico` in propuesta; a proposal is only rebuilt when its firma changes, and the firma does not include «another pending charge wants the same receipt», so a stored `unico` goes stale in both directions.

4. c17 COMPUTES LIVE, with the existing action 'gasto' plus datos.recibo (no new action, no c6 option).
- fn_bandeja_validar ('gasto'): with datos.recibo it checks the candidate through fn_banco_sin_foto, takes cuenta, proyecto_id and co from the receipt, returns `exacto` when unico, and builds the text. Without datos.recibo, if what was asked (cuenta + obra) is exactly what the only strict candidate says, it attaches the receipt itself: a classification that says the same as the expense is linked instead of braked.
- fn_bandeja_puerta ('gasto'): passes co, recibo and exacto in the line.
- fn_bandeja_hacer: a narrow branch in the «solo» gate for datos.recibo (below); «recordar» is ignored for these.
- fn_bandeja_recomendar: a branch before the 'ticket_en_bandeja' aviso (texts in auto_or_one_tap). For 'sin_ticket' cards it is called only after a cheap prefilter (some sin_foto or annulled no-photo receipt in the window).
- fn_bandeja_solo: a new first pass, before the early return and not in the C-F31 mode.
- fn_bandeja_control: cuadre 20 exception, one new cuadre and one new aviso (link_and_photo_later).
- bandeja_config.solo_sin_foto boolean not null default true, accepted by fn_bandeja_config. No checkbox in this version: the screen reads its config through fn_bandeja_leer, which perf20 is working on.
- c17 stays inert while fn_banco_sin_foto does not exist (to_regprocedure + execute, the pattern c17 uses for c10).

5. c3 (mark 2026120901 → 2026122001).
- New fn_puente_recibo_en_banco(bigint): sql, stable, revoked. The live (not reversed) asientos of origen movimientos_banco whose procedencia.recibos_sin_foto contains {recibo: N}: numbers, dates, amount, snapshot.
- New partial GIN index asientos_recibos_sin_foto_idx on ((procedencia->'recibos_sin_foto') jsonb_path_ops) where procedencia ? 'recibos_sin_foto'.
- fn_puente_recibo_plan: the link check goes right after the 'anulado' block and before everything else.
- fn_puente_no_se_borra: a linked receipt is not deleted (MX003 text). The trigger function fn_puente_recibos_guarda is NOT touched.
- fn_puente_recibo_doc, fn_puente_aplicar, fn_puente_marcar and the sin_foto motivo text are unchanged, so every other receipt keeps its firma and its text.

6. UNDO HOOK in fn_banco_descasar_interno (posted branch). It is the single path for descasar, «Es su recibo: cámbialo» (fn_banco_cambiar_por_ticket) and retiring a file. Before reversing it reads the asiento's recibos_sin_foto and locks those receipt rows; after the updates it runs fn_puente_recibo(N, 'banco') for each, inside a block whose handler calls fn_puente_marcar_error (never silent, never breaks the undo).

7. SCREEN (js/conta.js), small: the «¿Cuál es?» buttons accept entries with their own accion/datos (today the handler hardcodes 'banco'); a 'gasto' recommendation with datos.recibo is shown fixed (no obra selector, no «Repartir», no «Recordarlo»); the «Registrado solo» notification and footnote say «con el gasto que anotaste en Operaciones». The Operaciones line of the card travels in the recommendation's `porque`, and records carry it in their `texto`, so fn_bandeja_leer, fn_bandeja_recibos, fn_bandeja_opcion_texto and fn_bandeja_elige do not change.

REJECTED, as in the draft: letting c3 book the dictated expense once the bank proves it. The photo would then reverse and re-post, which is blocked inside confirmed conciliations and closed months. Also rejected: writing recibos.contabilizado_en = the bank asiento. c3's «documentos» control compares that column with the receipt's own bridge asiento and would go red, and fn_puente_aplicar would wipe it at the next re-plan.

## matching_rule

Computed by fn_banco_sin_foto at call time, never stored.

THE CHARGE m: estado 'pendiente', monto < 0, not an unresolved posible duplicado, and c6's stored motive is 'ticket_en_bandeja' or 'sin_ticket' (any other explanation of c6 wins).

THE EXPENSE r IS A STRICT CANDIDATE when all hold:
- recibos.estado = 'sin_foto' and c3 itself says so: its puente_documentos row is pendiente / 'sin_foto'. That one condition already means not annulled, after the corte, not being read;
- total not null and round(total, 2) > 0; contabilizado_en null and no live asiento of its own;
- not linked: no live bank asiento whose recibos_sin_foto names it;
- an obra that exists (not empty, not 'sin_asignar');
- its category has a row in mapeo_categoria_recibo whose account is active, imputable and a cost, an expense or a purchasable asset (the door re-checks with c3's own validators);
- AMOUNT: −round(r.total, 2) = m.monto, to the cent;
- ACCOUNT, only when the expense says which:
  - last 4 of a registered, active card → that card's account must be m.cuenta. Last 4 of a card of another account, or not registered → not a candidate (explained on the card);
  - else metodo_pago: 'credito' → m.cuenta is a liability (card) account; 'debito' or 'zelle' → an asset (bank) account; 'efectivo' and 'cuenta_proveedor' → never. recibos only allows those five values;
  - neither → any own account;
- DATE: the expense's date (fecha, or the Miami day it was entered) between [least(DTUSER, bank date) − 3, or bank date − 7 without DTUSER] and bank date + 3. This is R1's 'fuerte' window and the motor's window for waiting tickets.

`unico` (THE ONLY CASE THAT REGISTERS BY ITSELF) = strict, plus all of:
- r is m's only strict candidate, and no other waiting ticket of that exact amount competes for m;
- m is r's only pending charge that fits (counted over every pending charge);
- the expense is dated ON OR BEFORE the bank date (a charge does not post before its purchase);
- one corroboration beyond amount and date: its last 4 are this account's card, OR the bank description names its merchant (a whole word of 3+ letters of the proveedor, with a stop list: THE, INC, LLC, SIN, DECIR…);
- its category rule is CONFIRMED (confirmado_el not null). A rule in borrador never posts by itself;
- metodo_pago is not 'zelle'; the bank does not say the money goes to a lender; c6 offers no other option for the charge (no supplier-account payment);
- the charge is not inside a confirmed conciliation of its account.
Otherwise `por` gives the first reason: dos_gastos, dos_cargos, fecha_despues, sin_respaldo, regla_borrador, zelle, otras_opciones, conciliada.

NEAR MATCHES (`cerca`: never linked by themselves, the card says why):
- otro_total: same account and window, another total;
- tarjeta: its last 4 are another account's card, or a card that is not registered;
- forma: efectivo or cuenta_proveedor;
- sin_obra; sin_cuenta (category 'otro' has no account);
- anulado: exact amount, annulled, no photo;
- parte: same merchant, a larger total (a quote).

NOT IN THIS VERSION (the draft had them): one charge = the sum of two or three expenses, a charge as a PART of a quote, and accepting an expense with another total. They keep asking. The link format is already an array, so the sum can come later without touching c3.

MEASURED ON THE REAL-DATA COPY cf43_datos (I checked it before using it: puente 2026120901, banco 2026121801, Bandeja 2026121803; 22 sin_foto receipts; 158 pending movements). Measured with an SQL emulation of this rule, not with new code:
- 18 strict pairs, all unique and mutual: receipts 65, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 86, 87, 91, 92, 93, 94, 95;
- every expense is dated 0 to 3 days before or on its bank date; none after;
- 12 are corroborated by the card's last 4, 6 only by the merchant name (75, 76, 77, 78, 82, 84);
- none of the 18 charges has another option from c6, a second waiting ticket, or a confirmed conciliation;
- they are the 6 CES matches done by hand (65, 82, 86, 87, 94, 95), the Home Depot / Lowe's ones (79, 84, 91, 92; receipt 102 is not in this copy), and 8 CED ones that are not on the hand list (75, 76, 77, 78, 80, 81, 83, 93);
- still asking: 64, 67, 68, 69 (no exact charge);
- IN THE COPY EVERY CATEGORY RULE IS IN BORRADOR, so as it stands 0 register by themselves and the 18 are one tap; with 'material' confirmed, the 18 register by themselves.

## link_and_photo_later

THE LINK is the bank asiento itself: procedencia.recibos_sin_foto names the receipt, the line and the amount, and keeps a snapshot. It is valid while that asiento is live; reversing it voids the link. recibos.contabilizado_en stays null and there is no new table.

WHAT c3's PLAN ANSWERS FOR A LINKED RECEIPT (checked first, right after 'anulado', whatever its estado is by then):
- total, obra, CO and category equal the snapshot → no_aplica 'en_banco': «Ya está en el libro por el cargo de su banco: asiento N (cuenta, fecha, monto), con la obra X. La foto, si llega, queda como su comprobante; no entra otra vez.» It has no asiento of its own and leaves c3's bandeja.
- any of those four changed → pendiente 'en_banco_cambio': says what changed and «deshaz el registro de ese cargo (en la Bandeja o en Banco) y contéstalo otra vez». It never posts.
- annulled → no_aplica 'anulado', as today. The bank entry stays (the money did leave).
- deleting it → MX003 through fn_puente_no_se_borra.
- if a linked receipt ever had a live asiento of its own (a forged state), the plan answers no_aplica and fn_puente_aplicar reverses that asiento: it heals towards one expense.

PHOTO LATER. The 📷 of Operaciones writes ruta and estado 'leido' (js/app.js line 9339). The deferred trigger re-plans; the link check answers 'en_banco' again. Nothing is posted or reversed; the casado and the conciliations are not touched. The ledger is sealed, so the photo is not written into the asiento: it is reached through the link (asiento → recibo N → ruta). Race with the routine: both sides take the receipt row lock first, so either the photo commits first and the door then refuses, or the link commits first and the trigger then sees it.

IF THE CREW UPLOADS A NEW, SEPARATE RECEIPT with the photo: when both carry the same ticket number or the same photo, c3's duplicate check holds the new one. Otherwise c3 books it and the existing «Llegó su recibo» asks «Es su recibo: cámbialo» / «Es otra compra»; that works because the casado is 'clasificado' and the record is a 'gasto'. «Cámbialo» reverses the linked entry through the undo hook; the dictated expense goes back to waiting and should be annulled in Operaciones.

EVERY WAY IT COULD COUNT TWICE OR NOT AT ALL:
- ✎ in Operaciones always sends estado 'leido' (js/app.js lines 9309–9316). After the link that changes nothing. Before the link the expense stops being 'sin_foto' and follows c3's normal path (risks).
- Total, obra, CO or category corrected after the link → 'en_banco_cambio', never a second entry; aviso in the Bandeja control.
- Annulled after the link → the entry stays; the aviso says so.
- A hand classification of the same charge without the receipt → refused without a written reason, also when c3's row is stale.
- «Rehacer» of a linked receipt → MX008 (existing rule: a plan that does not post is not forced).
- Two expenses or two charges of the same amount → never by itself; the card asks.
- A refund of the purchase: the credit keeps today's path (Edgar says the account and the obra); it is not proposed from the linked expense. A dictated refund (negative total) is not covered.
- Cash and supplier-account expenses are never candidates; they wait for their photo as today.
- Closed month: the entry goes to the first day of the open month, as every classification; undo and redo follow c6's rules.
- Cost per obra: c10 and c12 read the ledger for everything after the corte (c12 reads recibos only for history before the ledger starts), so the linked expense counts once there, on the bank line with its obra and CO. Operaciones counts its own row once.

WHAT THE CONTROLS SEE:
- c3 «documentos»: green (contabilizado_en null, no bridge asiento).
- c6: an ordinary classification.
- c17 fn_bandeja_control: cuadre 20 accepts a record that entered by itself with datos.recibo only when its live asiento links that receipt for that amount. New CUADRE: no Operaciones expense is in the ledger twice (linked and also booked by c3, or linked by two live asientos). c9's closing row 184 stops the month on a red cuadre. New AVISO: a linked expense that changed, was annulled or no longer exists (closing row 185).

UNDO («Deshacer» in the Bandeja, «Des-casar» in Banco) RESTORES:
- the bank entry reversed, the casado undone, the charge pending again (blocked inside a confirmed conciliation, as today);
- the link void, and the receipt re-planned in the same transaction: without a photo it waits again as 'sin_foto';
- the charge never registers by itself again (a bandeja_hechos row undone, or a banco_casados row undone, for that movement). Its card offers the same expense with one button and says it was undone;
- no memory rule is created. The existing behaviour stays: undoing a record switches off «que lo siguiente entre solo» of that merchant, if it had one.
- If the photo had already arrived, c3's normal rules take the receipt: complete, it is booked by its bridge and R1 matches the charge with it (still once); incomplete, it waits in c3's bandeja and the charge shows today's «Ya subiste el recibo…».

## auto_or_one_tap

IT REGISTERS BY ITSELF when `unico` holds and «entra solo» and solo_sin_foto are on. Everything else is one tap or a question, never by itself.

WHY BY ITSELF:
- The Bandeja's own precedent for an exact, unambiguous match is c6's R1: a pending charge with one booked receipt of the same amount, its account and its window, mutual, is matched without a question, and its obra comes from the paper (c17's header: «El recibo subido a una obra sigue casando su cargo con esa obra por c6»).
- This rule uses the same test, adds a corroboration (the card's last 4 or the merchant named by the bank), and requires the expense to be dated on or before the bank date.
- c17 keeps job costs out of «entra solo» because «a qué obra fue no lo sabe una regla». Here the obra is not guessed: Edgar's own expense says it.
- The pending list told Edgar «la Bandeja lo registra con la obra de ese gasto», and he wants it to stop asking.

WHY IN THE BANDEJA'S ROUTINE (fn_bandeja_solo) and not in c6's motor: it posts a new asiento, so it must show in «Registrado solo» with its text and «Deshacer»; it obeys Edgar's switch; what he undid never comes back by itself; and the motor is not touched. No tope and no C-F30 job cap: the largest pending purchase (several thousand dollars) has to go in, and the obra is not a guess.

THE ROUTINE'S NEW PASS: charges from fn_banco_sin_foto(null) with unico = true, minus the ones undone before, limited by p.movimientos when given. Each goes through fn_bandeja_hacer(m, 'gasto', {recibo: N}, {fuente: 'solo'}); the «solo» gate recomputes unico and the door re-checks it under its locks ("exacto"). It shares the routine's clock; the screen already calls again while `completo` is false.

THE 11 CHARGES MATCHED BY HAND, ONCE THE ARREGLO IS PASTED:
- If production has the 'material' category rule confirmed and «entra solo» on: the Bandeja registers them BY ITSELF the next time it is opened with the phone code, or at the next run of the twice-daily task. On the copy that is the 6 CES (receipts 65, 82, 86, 87, 94, 95) and Home Depot / Lowe's 79, 84, 91, 92. Receipt 102 is not in the copy; it follows the same rule if it is sin_foto with the exact total. The 8 CED charges (75, 76, 77, 78, 80, 81, 83, 93) enter the same way.
- If 'material' is in borrador in production: none enters by itself; each shows one «Así es» with its obra. I could not see production: the copy has every rule in borrador, but file 18 says receipts 55 and 66 are already in the ledger by their bridge, which needs confirmed rules.
- Files 18 and 19 do NOT need to be pasted again.
- File 19 pasted again: the charges the Bandeja already registered answer «YA NO ESTABA PENDIENTE»; the ones still pending it registers itself, linked (a 'gasto' that says the same as the expense is linked), and its guard ACCEPTS through its second condition (fn_puente_recibo_plan answers 'no_aplica'). Its first condition (recibos.contabilizado_en = the charge's asiento) is never true with this design, on purpose.
- File 18 never registers its «B» charges. After the Bandeja registers them, its rows say «YA NO ESTABA PENDIENTE» and its «SIN GASTO DOBLE» row wrongly prints «OJO: 5 cargos con recibo están registrados de otra forma», because it only accepts casado_clase = 'recibo' with the receipt's own asiento.
- What must change in the files (not edited by me) is in risks.

CARD TEXTS (c17 builds them; names are placeholders). The Operaciones line goes in `porque`: «De Operaciones · 4-dic · Obra A · CO 3 · «Material de rough…» · sin foto».
- Registered by itself: «Registrado solo: $283.15 de ZZ SUPPLY (Amex, 4-dic) a Material de la obra Obra A, con el gasto que anotaste en Operaciones el 4-dic: «Material de rough…» (sin foto). El banco prueba el pago; si después subes la foto, se queda con este registro y no entra otra vez.»
- One tap: «Es el gasto que anotaste en Operaciones el 4-dic: $283.15 de Material a Obra A (CO 3). Lo registro con esa obra.» plus why it did not enter by itself, one of:
  - «lo fechaste después de que el banco lo cobró»;
  - «ni la tarjeta ni el comercio lo confirman»;
  - «la regla de esa categoría está sin confirmar»;
  - «es un Zelle»;
  - «el banco también lo ve como pago a un proveedor»;
  - «su mes ya está conciliado».
- Two expenses: «Anotaste en Operaciones dos gastos de $66.40 esos días: uno a Obra A y otro a Obra B. ¿Cuál es este cargo? (Si es el mismo anotado dos veces, anula uno en Operaciones.)» [Material · Obra A] [Material · Obra B]
- Two charges: «El gasto de $48.10 que anotaste el 25-nov (Obra A) cuadra con dos cargos del banco: este y el del 26-nov. No lo registro solo: ¿es este?» [Sí, es este]
- Another total: «Anotaste en Operaciones un gasto parecido (Obra A, 9-nov) por $613.27, y el banco cobró $615.00. Si es el mismo, corrige el total del gasto en Operaciones y este cargo entra con su obra.»
- Other card: «…dice que se pagó con la tarjeta ····1234, que es de otra cuenta (o no está dada de alta): corrígelo en el gasto.»
- Annulled: «Había un gasto de $X en Operaciones por este monto, pero está anulado: no lo uso.»
- A quote: «Ojo: anotaste en Operaciones un gasto de ese comercio por $4,989.71 (más que este cargo). Si este cargo es una parte de él, no lo uno solo: regístralo con su obra.»
- Already undone: «Deshiciste el registro de este cargo con el gasto de Operaciones del 4-dic (Obra A). Si era ese, únelo otra vez:» [Es ese gasto]
- Changed later (control aviso): «Este cargo entró con un gasto de Operaciones que después cambió (o se anuló): deshaz su registro y contéstalo otra vez.»
- Notification: «Registrado solo: N cargos por $X con el gasto que anotaste en Operaciones (su obra y su CO). Está en la Bandeja, en «Registrado solo»: ahí se deshace.»

## files_to_change

All in the worktree $S/cf43 (branch cf43, clean at 678bef1; see risks for what the earlier builder left).

$S/cf43/docs/conta/c3-puentes.sql (mark 2026120901 → 2026122001)
- header entry (C-F43) and contract point 2;
- NEW index asientos_recibos_sin_foto_idx (block A);
- NEW fn_puente_recibo_en_banco(bigint), revoked;
- CHANGED fn_puente_recibo_plan (the link branch: en_banco / en_banco_cambio);
- CHANGED fn_puente_no_se_borra (a linked receipt);
- CHANGED fn_puente_version; the closing seal (fn_libro_huellas_sellar).
- NOT touched: fn_puente_recibos_guarda, fn_puente_recibos_despues, fn_puente_recibo_doc, fn_puente_aplicar, fn_puente_marcar, fn_puentes_correr, fn_puentes_verificar.

$S/cf43/docs/conta/c6-banco.sql (mark 2026121801 → 2026122001, or the next free one if perf20 takes it)
- header «C-F43»;
- NEW fn_banco_sin_foto(uuid): not definer, granted to authenticated only;
- CHANGED fn_banco_clasificar (the "recibo"/"exacto" line, the waiting-ticket check, procedencia, the c3 re-plan);
- CHANGED fn_banco_descasar_interno (the undo hook);
- CHANGED fn_banco_version; huellas;
- regenerate c6-banco-parte1.sql, -parte2.sql and -parte3.sql in the same folder with the repo's c6 splitter.
- NOT touched: fn_banco_casar_interno, fn_banco_proponer, fn_banco_proponer_base, fn_banco_casar_con, fn_banco_cambiar_por_ticket, fn_banco_tickets_llegados, fn_banco_control.

$S/cf43/docs/conta/c17-bandeja.sql (mark 2026121803 → 2026122001)
- header entry; «NADA INSEGURO ENTRA SOLO» gets the exception and its reason;
- bandeja_config: add column solo_sin_foto boolean not null default true;
- CHANGED fn_bandeja_validar, fn_bandeja_puerta, fn_bandeja_hacer, fn_bandeja_recomendar, fn_bandeja_solo, fn_bandeja_control, fn_bandeja_config, fn_bandeja_version.
- NOT touched: fn_bandeja_leer, fn_bandeja_recibos, fn_bandeja_opcion_texto, fn_bandeja_elige, fn_bandeja_deshacer, fn_bandeja_grupo, fn_bandeja_recordar.

$S/cf43/js/conta.js
- the «¿Cuál es?» click handler (around line 5485): an entry with its own accion/datos is sent as such;
- bnObraDe, the «Repartir» test and bnRecordarHTML: a 'gasto' with datos.recibo is fixed;
- bandejaSolo's notification (line 4665) and the footnote under «Registrado solo».

$S/cf43/docs/conta/arreglos/2026-12-20-gasto-sin-foto.sql (new, ONE file)
- MX000 with nothing touched unless the marks are exactly Bandeja 2026121803, banco 2026121801 and c3 2026120901, or the three new ones (re-paste);
- order c3 → c6 → c17; each function byte-identical to its layer file (md5 check); the index and the column with «if not exists»; huellas resealed;
- prints only at the end, as «ok: …» rows: the three marks; the controls; whether the category rules are confirmed; the dry run from fn_banco_sin_foto(null) («N cargos entran solos al abrir la Bandeja (recibos …); M con un toque (recibos …, por qué)»); and «aviso» rows for an already-classified charge that has an exact sin_foto expense and for a switch that is off;
- it registers nothing itself; estimated around 300 KB, under 480 KB. The coordinator may regenerate it at integration with perf20.

Tests and docs: docs/conta/c3-pruebas.sql, c6-pruebas.sql, c17-pruebas.sql (and the P1/P2 parts regenerated with tools/partir-pruebas.py), pruebas/conta/pantalla.js, pruebas/conta/c6-concurrencia.sh, pruebas/conta/README.md.

Not touched, as required: es_dueno(), cliente.html, gc.html, js/alcance.js, css/portal.css, js/portal-frases.js, docs/sql/, pruebas/e0.js, pruebas/e13.js, supabase/functions/stripe/, js/app.js, js/db.js, index.html, sw.js. No new SECURITY DEFINER (two new functions, both invoker); existing grants unchanged; one new grant, on the new fn_banco_sin_foto, to authenticated.

Publication order: the app version first, or in the same sitting as the arreglo. With the new SQL and the old screen, the registration and the one-tap card work; only the «¿Cuál es?» buttons of the ambiguous case fail, with «Esa opción ya no está…».

## tests_to_add

All fixtures invented (ZZ names, negative ids, the suites' test cards and obras). Each new test must fail with the code of 678bef1 and pass with the new code. Existing tests must give identical rows: no existing fixture has a sin_foto receipt with an exact pending charge (c3 test 30 has a sin_foto receipt without a charge; c6 132 and the c17 ticket test use 'leido' receipts).

c3-pruebas 148–150:
- 148: a bank asiento that links the receipt (posted by the internal door, origen movimientos_banco) → no_aplica 'en_banco', no asiento of its own, «documentos» green; fn_puente_recibo_plan answers 'no_aplica'.
- 149: photo arrives (ruta + 'leido', with confirmed test rules) → still 'en_banco', zero new asientos; ✎ (estado 'leido', same data) → the same; total, obra, CO or category changed → pendiente 'en_banco_cambio', nothing posted; annulled → 'anulado'; delete → MX003; «rehacer» → MX008; a forged double (own asiento + link) → the plan reverses the own asiento.
- 150: the bank asiento reversed → back to pendiente 'sin_foto'; with a photo and confirmed rules it books by its bridge. Tests 30 and 71 unchanged; the firma of unlinked receipts unchanged.

c6-pruebas 209–215:
- 209: fn_banco_sin_foto for a unique pair, called as the owner by the API role and from the door: one estricto, unico, por_tarjeta. fn_banco_clasificar with {"recibo": N, "exacto": true} posts Dr the category account with obra and CO / Cr the card, procedencia with the link, casado 'clasificado', c3 flips; cuadres 51/57/59 green; the stored proposal JSON of the movement is byte-identical to before.
- 210: account rules (last 4 of another account's card, unknown last 4, credito against a bank account, debito against a card, efectivo, cuenta_proveedor, nothing said).
- 211: window (8 days before = no; dated after the bank date = strict but not unico).
- 212: two expenses, two charges, another exact waiting 'leido' ticket, borrador rule, zelle, merchant not named and no last 4 → strict, not unico; "exacto" refused with MX008 and nothing posted; without "exacto" Edgar's choice posts.
- 213: a hand classification without "recibo" → MX008 without motivo, also with c3's row forced stale; with a motivo it posts unlinked and the expense stays a candidate for another charge.
- 214: undo (fn_banco_descasar) → reverso, link void, receipt back to pendiente, charge pending; redo links again; inside a confirmed conciliation the undo is refused as today; undo with photo + confirmed rules → the receipt is booked once and R1 matches: exactly one live expense.
- 215: c3 older than the new mark → the door refuses; a line with "recibo" on a deposit, with two lines or with a monto → refused.

c17-pruebas 120–125 (b17_montar parks solo_sin_foto = false; the new tests turn it on with p.movimientos limited to their own):
- 120: the routine registers the unique match, including one of 7,500 (no tope); the record has its text, cuadre 20 green, «Registrado solo» shows it; with the category rule in borrador it does not enter and the card is one tap.
- 121: Deshacer → pending, never by itself again, the card offers the same expense with one button; no memory rule created.
- 122: solo or solo_sin_foto off → one tap «Así es» registers the same; a plain 'gasto' with the expense's own account and obra is linked; with another obra it is braked and says what to correct.
- 123: the ambiguous cards (two expenses, two charges, another total, other card, annulled, quote) with their reasons and buttons; none enters by the routine.
- 124: photo later → no second expense, «Llegó su recibo» empty, cuadre 57 green; a separate new receipt → the existing one-tap flow, and «Es su recibo: cámbialo» leaves one expense and the dictated one waiting.
- 125: changed or annulled after → the new aviso; a forged second link or a forged own asiento → the new cuadre red (and c9's row 184 with it); cuadre 20 red for a forged «entró solo» record without its link.
- Updates: test 1 (mark, functions), 3 (permissions: no SECURITY DEFINER; fn_banco_sin_foto executable by authenticated only), the control tests.

Concurrency (pruebas/conta/c6-concurrencia.sh, new scene): the photo upload and the door at the same time, in both orders, plus undo against photo: exactly one live expense, no deadlock.

Screen (pruebas/conta/pantalla.js): the fixed recommendation with the Operaciones line, the buttons that send 'gasto' with datos.recibo, «Registrado solo» with such a record, the notification text. node pruebas/conta/pantalla.js must end «Todo en orden», and every pruebas/e*.js must pass except e27's known estimator row.

Runs before and after, on a fresh bench, on cf43_prod (from t118_prod_base) and on cf43_datos: c2, c3, c4, c6, c8, c9, c10, c16, c17. Rows identical apart from the new and updated ones. Also c17-volumen.sh (400 and 1000 pending: the read with the new branch, and the routine) and c6-volumen.sh.

Arreglo, on fresh copies: paste twice (identical «ok» rows); each wrong mark → MX000 with nothing touched; md5 of every function against its layer file; size; EXPLAIN shows the partial GIN index used by fn_puente_recibo_en_banco. Then on cf43_datos as the owner, both states: with the rules as they are (0 by themselves, 18 one tap) and with 'material' confirmed (the 18 by themselves; 64, 67, 68, 69 still asking; photo simulated on 94 → zero new asientos). Then paste copies of files 18 and 19 from $S/entrega-20dic over it and record what they print.

## risks

WHAT I CHANGED FROM THE DRAFT, AND WHY
1. Door: fn_banco_clasificar with a "recibo" line instead of a new branch in fn_banco_casar_con. The draft's branch re-validated only its own rule and skipped the classification door's guards (free ledger line, apertura, other side, supplier payment, stale proposal).
2. Candidates are computed live by one granted, invoker function; nothing is stored in c6's proposal. The stored `unico` would go stale because the movement's firma does not include mutuality. c17 cannot call c3/c6 internals (verified), so the draft's «revoked from everyone» helper could not have been used by c17 at all.
3. Scope cut: no sum of several expenses, no «part of a quote», no «accept another total». The real split quote (receipts 68/69 against several charges of other amounts and other obra splits) would not have matched the draft's «parte» either.
4. By itself only with a CONFIRMED category rule. The draft took the account from a rule in borrador.
5. By itself only when the expense is dated on or before the bank date and is corroborated by the card's last 4 or the merchant name. The draft accepted 3 days after and no corroboration, which is the case c17's header records as a past incident (an earlier charge taking a later receipt).
6. The action is 'gasto' with datos.recibo, not a c6 option through 'banco'. So fn_bandeja_recibos, fn_bandeja_leer, fn_bandeja_opcion_texto and fn_bandeja_elige do not change, and a classification that says the same as the expense is linked.
7. The delete rule goes in the helper fn_puente_no_se_borra, not in the trigger function every receipt upload passes through.
8. The undo hook locks the receipt before reversing and marks an error instead of swallowing it.
9. No checkbox in this version (it needs fn_bandeja_leer); the switch exists as a column.

RESIDUAL RISKS
1. PRODUCTION'S RULES. The copy has every mapping rule in borrador and lacks receipts 53–58, 60–63, 66, 70–74, 88–90 and 96 onward; file 18 says 55 and 66 are booked. The copy is not production for c3. One read-only query decides between «by itself» and «one tap»: select categoria, confirmado_el from mapeo_categoria_recibo. Decision for the coordinator: accept one tap where a rule is in borrador, or confirm 'material' once.
2. ✎ BEFORE THE LINK. The app's ✎ always sends estado 'leido', so a dictated expense edited with ✎ before its charge is registered stops being 'sin_foto'. Complete, c3 books it by itself and R1 matches the charge (still once). Missing the card's last 4, it waits with «le falta un dato», as hand-noted receipts do today. Corrections through the Claude connector keep 'sin_foto'. Follow-up if wanted: also accept no-photo receipts that wait only for the card or the payment method.
3. A UNIQUE BUT WRONG MATCH (another purchase of the same amount, same card, same days, whose own charge has not arrived). The date direction and the corroboration reduce it; «Registrado solo» and Deshacer remain.
4. AFTER AN UNDO, if the photo is there and c3 books the receipt, R1 can match the same charge again. R1 only remembers the same line, and changing that means editing the motor. Not done.
5. SPLIT QUOTES are not covered. Receipts 68 and 69 keep waiting; if they ever get a photo, c3 books them on top of the charges registered by hand. They should be annulled or replaced in Operaciones.
6. The crew's own dictation (compra_sin_recibo) saves the expense without a total, so it never matches until someone puts the total. The 22 with a total came from registrar_gasto.
7. A linked expense that changes is not corrected by itself; Edgar undoes and answers again. The undo button is on the Bandeja for 14 days; after that, Banco → Movimientos.
8. The Operaciones app keeps showing a linked expense as «Falta foto» (app.js is off limits). Harmless.
9. perf20 has no change in its worktree yet (checked read-only). Likely meeting points: the c6 and c17 marks, js/conta.js, and fn_bandeja_leer if a checkbox is added later.
10. The c17 suites run on real data in production (P2): without parking solo_sin_foto in b17_montar the routine would register real charges inside the test transaction.
11. A charge already inside a confirmed conciliation is offered with one tap, never by itself.

WHAT MUST CHANGE IN THE TWO PRIVATE FILES (reported, not edited)
- 18-PEGAR-home-depot-lowes.sql: its `casado_rec` test and the «YA CASADO CON SU RECIBO» branch must also accept a charge that is casado, clase 'clasificado', whose asiento's procedencia->'recibos_sin_foto' contains {"recibo": N}; otherwise «SIN GASTO DOBLE» prints a false «OJO» for the 5 «B» charges. Its «cuando el recibo entre al libro casa solo» text no longer describes them.
- 19-PEGAR-ces.sql: works as it is (its guard accepts through 'no_aplica'). Cosmetic: when the Bandeja registered the 6 first, «TOTAL» says 1 of 7; it could count a live record whose datos.recibo is its receipt. Its «ESPERA … la app todavía no deja unirlo» text is obsolete. Passing datos.recibo explicitly is the stricter option.

WHAT THE EARLIER BUILDER LEFT (checked first)
- Worktree cf43: clean, at 678bef1, no commits, no stash. Nothing to keep or redo there.
- $S/cf43-trabajo: helper scripts and logs only; its baseline run stopped after the c2 suite.
- Databases: cf43_datos (verified, reusable, with the caveat of risk 1); cf43_cero_a, cf43_prod_a and cf43_datos_a hold an interrupted baseline and should be rebuilt.
- I created no database, changed no file in any worktree, committed nothing and pushed nothing.
