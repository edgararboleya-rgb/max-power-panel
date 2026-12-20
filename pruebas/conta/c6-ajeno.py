#!/usr/bin/env python3
# =====================================================================
# c6-ajeno.py — las ESCENAS con que c6-ajeno.sh compara la búsqueda de «lo
# ajeno» del control del banco de hoy (fn_banco_control, el camino corto del
# 20-dic-2026, C-F41 lote 3) con la de antes (la misma función del árbol de
# antes, puesta al lado con otro nombre: zz_control_viejo). Escribe por la
# salida un SQL para psql: cada escena crea, en su transacción, funciones,
# vistas, triggers o reglas de mentira (todas «c6x_…»), pide el control a
# las dos, compara TODAS sus filas letra por letra y lo deshace. Una línea
# por escena: nombre | IGUALES o DISTINTAS | lo que nombra la nueva | lo que
# nombraba la de antes.
#
# Qué escenas: una SECURITY DEFINER que lee el banco directo, por una ayuda,
# por una cadena de ayudas, por una vista, por una dependencia (cuerpo
# «begin atomic»), en mayúsculas, con espacios raros antes del paréntesis;
# lo que NO cuenta (solo en un comentario, entre comillas, un nombre más
# largo, sin API, de una extensión, sellada por c2); letras que no son a-z
# pegadas al nombre; triggers, reglas y vistas ajenas; y 40 grafos de
# llamadas al azar (semilla fija) con lectoras, SECURITY DEFINER y permisos
# repartidos al azar. No usa ningún dato: solo el catálogo.
# =====================================================================
import random, sys
E = []
def esc(nombre, sql): E.append((nombre, sql))
SD = "language sql stable security definer set search_path = public, pg_temp"
SI = "language sql stable set search_path = public, pg_temp"
G = "grant execute on function {} to authenticated;"
def fn(n, cuerpo, definer=False, grant=False, args="", ret="bigint", lang=None, esquema="public"):
    s = f"create function {esquema}.{n}({args}) returns {ret} {lang or (SD if definer else SI)} as $f$ {cuerpo} $f$;"
    s += f" revoke execute on function {esquema}.{n}({args}) from public, anon, authenticated, service_role;"
    if grant: s += " " + G.format(f"{esquema}.{n}({args})")
    return s
esc("01 limpio", "select 1;")
esc("02 definer lee directo", fn("c6x_d", "select count(*) from public.movimientos_banco", True, True))
esc("03 definer por ayuda", fn("c6x_a", "select count(*) from public.movimientos_banco") + fn("c6x_d", "select public.c6x_a()", True, True))
esc("04 cadena de 5", fn("c6x_a5", "select count(*) from public.banco_casados") + fn("c6x_a4", "select c6x_a5()") + fn("c6x_a3", "select c6x_a4 ()") +
    fn("c6x_a2", "select c6x_a3\n ()") + fn("c6x_a1", "select public.c6x_a2()") + fn("c6x_d", "select c6x_a1()", True, True))
esc("05 solo en comentarios", fn("c6x_d", "select 1::bigint /* from movimientos_banco c6x_a() */ -- archivos_banco fn_banco_version()\n", True, True) + fn("c6x_a", "select count(*) from public.movimientos_banco"))
esc("06 compuesto en una cadena", fn("c6x_d", "select length('movimientos_banco')::bigint", True, True))
esc("07 simple en una cadena", fn("c6x_d", "select length('from prestamos, (conciliaciones')::bigint", True, True))
esc("08 simple tras from", fn("c6x_d", "select count(*) from prestamos", True, True))
esc("09 simple tras coma", fn("c6x_d", "select count(*) from cuentas c , conciliaciones k", True, True))
esc("10 mayúsculas", fn("c6x_d", "SELECT COUNT(*) FROM PUBLIC.MOVIMIENTOS_BANCO", True, True))
esc("11 ayuda en mayúsculas y espacio", fn("c6x_a", "select count(*) from public.movimientos_banco") + fn("c6x_d", "SELECT PUBLIC.C6X_A\t (  )", True, True))
esc("12 ayuda entre comillas", fn("c6x_a", "select count(*) from public.movimientos_banco") + fn("c6x_d", 'select public."c6x_a"()', True, True))
esc("13 nombre más largo", fn("c6x_a", "select count(*) from public.movimientos_banco") + fn("c6x_a2", "select 1::bigint") + fn("xc6x_a", "select 2::bigint") + fn("c6x_d", "select c6x_a2() + xc6x_a()", True, True))
esc("14 definer sin API", fn("c6x_d", "select count(*) from public.movimientos_banco", True, False))
esc("15 definer con anon", fn("c6x_d", "select count(*) from public.movimientos_banco", True, False) + " grant execute on function public.c6x_d() to anon;")
esc("16 trigger definer", "create function public.c6x_t() returns trigger language plpgsql security definer set search_path = public, pg_temp as $f$ begin perform count(*) from public.movimientos_banco; return new; end $f$; create trigger c6x_tg before insert on public.horas for each row execute function public.c6x_t();")
esc("17 trigger definer por ayuda", fn("c6x_a", "select count(*) from public.archivos_banco") + "create function public.c6x_t() returns trigger language plpgsql security definer set search_path = public, pg_temp as $f$ begin perform c6x_a(); return new; end $f$; create trigger c6x_tg before insert on public.horas for each row execute function public.c6x_t();")
esc("18 definer llama a una de c6", fn("c6x_d", "select public.fn_banco_version()", True, True))
esc("19 definer nombra el prefijo de c6", fn("c6x_d", "select length('fn_banco_no_existe (')::bigint", True, True))
esc("20 cuerpo estándar, depende de la tabla", "create function public.c6x_d() returns bigint language sql stable security definer set search_path = public, pg_temp begin atomic select count(*) from public.banco_casados; end; revoke execute on function public.c6x_d() from public, anon, authenticated, service_role; grant execute on function public.c6x_d() to authenticated;")
esc("21 cuerpo estándar, depende de la ayuda", fn("c6x_a", "select count(*) from public.movimientos_banco") + "create function public.c6x_d() returns bigint language sql stable security definer set search_path = public, pg_temp begin atomic select public.c6x_a(); end; revoke execute on function public.c6x_d() from public, anon, authenticated, service_role; grant execute on function public.c6x_d() to authenticated;")
esc("22 ayuda estándar que depende, definer por nombre", "create function public.c6x_a() returns bigint language sql stable set search_path = public, pg_temp begin atomic select count(*) from public.prestamos; end;" + fn("c6x_d", "select c6x_a()", True, True))
esc("23 llama a una sellada por c2", fn("c6x_d", "select (public.fn_verificar_cadena()).ok::int::bigint", True, True))
esc("24 ayuda en otro esquema", "create schema c6x_otro; grant usage on schema c6x_otro to authenticated;" + fn("c6x_a", "select count(*) from public.movimientos_banco", esquema="c6x_otro") + fn("c6x_d", "select c6x_otro.c6x_a()", True, True))
esc("25 mismo nombre en dos esquemas", "create schema c6x_otro;" + fn("c6x_a", "select count(*) from public.movimientos_banco", esquema="c6x_otro") + fn("c6x_a", "select 1::bigint") + fn("c6x_d", "select public.c6x_a()", True, True))
esc("26 procedimiento de ayuda", "create procedure public.c6x_p() language plpgsql as $f$ begin perform count(*) from public.movimientos_banco; end $f$;" + "create function public.c6x_d() returns void language plpgsql security definer set search_path = public, pg_temp as $f$ begin call c6x_p(); end $f$; revoke execute on function public.c6x_d() from public; grant execute on function public.c6x_d() to authenticated;")
esc("27 recursión mutua", fn("c6x_a", "select 1::bigint") + fn("c6x_b", "select case when false then c6x_a() else (select count(*) from public.movimientos_banco) end") + "create or replace function public.c6x_a() returns bigint language sql stable set search_path = public, pg_temp as $f$ select c6x_b() $f$;" + fn("c6x_d", "select c6x_a()", True, True))
esc("28 sobrecargas", fn("c6x_a", "select 1::bigint") + fn("c6x_a", "select count(*) from public.movimientos_banco", args="p int") + fn("c6x_d", "select c6x_a()", True, True))
esc("29 por la vista del banco", fn("c6x_d", "select count(*) from v_banco_saldos", True, True))
esc("30 vista ajena sin invoker y definer que la lee", "create view public.c6x_v as select m.cuenta from public.movimientos_banco m;" + fn("c6x_d", "select count(*) from c6x_v", True, True))
esc("31 ayuda solo en un comentario", fn("c6x_a", "select count(*) from public.movimientos_banco") + fn("c6x_d", "select 1::bigint -- c6x_a()\n /* c6x_a() */", True, True))
esc("32 ayuda en una cadena", fn("c6x_a", "select count(*) from public.movimientos_banco") + fn("c6x_d", "select length('c6x_a(')::bigint", True, True))
esc("33 ayuda de nombre raro", 'create function public."c6x-a"() returns bigint language sql stable as $f$ select count(*) from public.movimientos_banco $f$;' + fn("c6x_d", 'select public."c6x-a"()', True, True))
esc("34 definer de una extensión", fn("c6x_d", "select count(*) from public.movimientos_banco", True, True) + " alter extension pgcrypto add function public.c6x_d();")
esc("35 ayuda de una extensión", fn("c6x_a", "select count(*) from public.movimientos_banco") + " alter extension pgcrypto add function public.c6x_a();" + fn("c6x_d", "select c6x_a()", True, True))
esc("36 nombre con eñe en la base (búsqueda de antes)", 'create function public."c6x_año"() returns bigint language sql stable as $f$ select 1::bigint $f$;' + fn("c6x_a", "select count(*) from public.movimientos_banco") + fn("c6x_d", "select c6x_a()", True, True))
esc("37 nombre con eñe que lee, llamado", 'create function public."c6x_año"() returns bigint language sql stable as $f$ select count(*) from public.movimientos_banco $f$;' + fn("c6x_d", 'select public.c6x_año()', True, True))
PLD = "language plpgsql stable security definer set search_path = public, pg_temp"
def pl(n, cuerpo, grant=True):
    return f"create function public.{n}() returns bigint {PLD} as $f$ begin return ({cuerpo}); end $f$; revoke execute on function public.{n}() from public, anon, authenticated, service_role;" + (" " + G.format(f"public.{n}()") if grant else "")
LEE = "select count(*) from public.movimientos_banco"
esc("38 ayuda con mayúsculas en su nombre", 'create function public."C6X_Ayuda"() returns bigint language sql stable as $f$ select count(*) from public.movimientos_banco $f$;' + pl("c6x_d", 'c6x_ayuda()'))
esc("49 espacios raros antes del paréntesis", fn("c6x_a", LEE) + pl("c6x_d", "c6x_a\r\n\t \f  ()"))
esc("50 espacio duro antes del paréntesis", fn("c6x_a", LEE) + pl("c6x_d", "c6x_a\u00a0()"))
esc("51 letra con acento pegada delante", fn("c6x_a", LEE) + pl("c6x_d", "length('ñc6x_a()')"))
esc("52 letra con acento pegada detrás", fn("c6x_a", LEE) + pl("c6x_d", "length('c6x_añ()')"))
esc("53 signo kelvin por k", fn("c6x_k", LEE) + pl("c6x_d", "length('c6x_\u212a()')"))
esc("54 ese larga por s", fn("c6x_s", LEE) + pl("c6x_d", "length('c6x_\u017f()')"))
esc("55 i sin punto y con punto", fn("c6x_i", LEE) + pl("c6x_d", "length('c6x_\u0131() C6X_\u0130()')"))
esc("56 nombre de solo guiones bajos y números", 'create function public._12() returns bigint language sql stable as $f$ select count(*) from public.movimientos_banco $f$;' + pl("c6x_d", "_12()"))
esc("57 ayuda llamada count", "create function public.count(p text) returns bigint language sql stable as $f$ select count(*) from public.movimientos_banco $f$;" + pl("c6x_d", "(select count(1))"))
esc("58 ayuda limpia que depende de una que lee", fn("c6x_a", LEE) + "create function public.c6x_b() returns bigint language sql stable set search_path = public, pg_temp begin atomic select public.c6x_a(); end;" + pl("c6x_d", "c6x_b()"))
esc("59 dos nombres, uno prefijo del otro, los dos existen", fn("c6x_a", LEE) + fn("c6x_ab", "select 1::bigint") + pl("c6x_d", "c6x_ab()"))
esc("60 punto y coma y paréntesis pegados", fn("c6x_a", LEE) + pl("c6x_d", "(c6x_a())+(0)"))
esc("61 la definer es candidata y la llama otra definer limpia", fn("c6x_a", LEE) + pl("c6x_d1", "c6x_a()") + pl("c6x_d2", "c6x_d1()"))
esc("62 definer sin API que lee, llamada por una invoker con API", pl("c6x_d", "(" + LEE + ")", grant=False) + fn("c6x_i", "select c6x_d()", False, True))
esc("63 nombre de función con dólar", 'create function public."c6x$a"() returns bigint language sql stable as $f$ select count(*) from public.movimientos_banco $f$;' + pl("c6x_d", 'c6x$a()'))
esc("64 comentario de bloque de varias líneas con la llamada", fn("c6x_a", LEE) + pl("c6x_d", "1 /* \n c6x_a() \n */ + 0"))
esc("65 comentario anidado", fn("c6x_a", LEE) + pl("c6x_d", "1 /* a /* b */ c6x_a() */ + 0"))
esc("66 guiones dentro de una cadena", fn("c6x_a", LEE) + pl("c6x_d", "length('-- ') + c6x_a()"))
esc("67 mayúsculas del todo en ayuda y tabla", 'create function public."C6X_A"() returns bigint language sql stable as $f$ SELECT COUNT(*) FROM "public"."banco_casados" $f$;' + pl("c6x_d", 'C6X_A()'))
esc("68 agregada ajena", "create function public.c6x_sf(bigint, bigint) returns bigint language sql as $f$ select (select count(*) from public.movimientos_banco) $f$; create aggregate public.c6x_agg(bigint) (sfunc = public.c6x_sf, stype = bigint);" + pl("c6x_d", "(select c6x_agg(1::bigint))"))
esc("39 definer plpgsql con dinámico", "create function public.c6x_d() returns bigint language plpgsql security definer set search_path = public, pg_temp as $f$ declare n bigint; begin execute 'select count(*) from ' || 'movimientos' || '_banco' into n; return n; end $f$; grant execute on function public.c6x_d() to authenticated;")
esc("40 dos definer, una lee y otra no", fn("c6x_a", "select count(*) from public.movimientos_banco") + fn("c6x_d1", "select c6x_a()", True, True) + fn("c6x_d2", "select 7::bigint", True, True))
esc("41 ayuda que llama a c6 por dependencia", "create function public.c6x_a() returns bigint language sql stable set search_path = public, pg_temp begin atomic select public.fn_banco_version(); end;" + fn("c6x_d", "select c6x_a()", True, True))
esc("42 comentario sin cerrar y cadena con comentario", fn("c6x_a", "select count(*) from public.movimientos_banco") + fn("c6x_d", "select length('/* ')::bigint + c6x_a() + length(' */')", True, True))
esc("43 regla ajena", "create rule c6x_r as on insert to public.horas do also select count(*) from public.archivos_banco;")
esc("44 materializada", "create materialized view public.c6x_m as select cuenta from public.movimientos_banco; grant select on public.c6x_m to authenticated;")
esc("45 definer service_role", fn("c6x_d", "select count(*) from public.movimientos_banco", True, False) + " grant execute on function public.c6x_d() to service_role;")
esc("46 la ayuda lee por un nombre simple con esquema", fn("c6x_a", 'select count(*) from "public" . "prestamos"') + fn("c6x_d", "select c6x_a()", True, True))
esc("47 cadena larga de 9", "".join(fn(f"c6x_a{i}", f"select c6x_a{i+1}()" if i < 9 else "select count(*) from public.banco_casado_lineas") for i in range(9, 0, -1)) + fn("c6x_d", "select c6x_a1()", True, True))
esc("48 definer llama a muchas limpias", "".join(fn(f"c6x_l{i}", f"select {i}::bigint") for i in range(1, 30)) + fn("c6x_d", "select " + " + ".join(f"c6x_l{i}()" for i in range(1, 30)), True, True))

# grafos al azar
rnd = random.Random(20261220)
for k in range(1, 41):
    n = rnd.randint(6, 28)
    s = ""
    lee = [rnd.random() < 0.12 for _ in range(n)]
    sd = [rnd.random() < 0.25 for _ in range(n)]
    gr = [rnd.random() < 0.7 for _ in range(n)]
    # primero todas vacías (para poder llamarse entre sí en cualquier orden), después su cuerpo
    cuerpos = []
    for i in range(n):
        ll = [j for j in range(n) if j != i and rnd.random() < (2.2 / n)]
        partes = []
        for j in ll:
            forma = rnd.choice(["c6x_g{}()", "public.c6x_g{}()", "C6X_G{} ()", "c6x_g{}\n(  )", "/* c6x_g{}() */ 0", "length('c6x_g{}(')", "-- c6x_g{}()\n 0", "c6x_g{}0()", 'public."c6x_g{}"()'])
            f = forma.format(j)
            if forma == "c6x_g{}0()": f = "0"   # (no existe c6x_gN0: se deja en 0; el caso «nombre más largo» va arriba)
            partes.append(f)
        if lee[i]:
            partes.append(rnd.choice(["(select count(*) from public.movimientos_banco)", "(select count(*) from PRESTAMOS)", "(select count(*) from v_banco_bandeja)", "length('archivos_banco')", "(select fn_banco_version())", "(select count(*) from cuentas, conciliaciones)"]))
        if not partes: partes = ["1"]
        cuerpos.append("select (" + " + ".join(partes) + ")::bigint")
    for i in range(n):
        s += fn(f"c6x_g{i}", "select 0::bigint", sd[i], sd[i] and gr[i])
    for i in range(n):
        s += f" create or replace function public.c6x_g{i}() returns bigint {SD if sd[i] else SI} as $f$ {cuerpos[i]} $f$;"
    esc(f"az{k:02d} grafo de {n}", s)

out = ["\\set QUIET on", "\\pset tuples_only on", "\\pset format unaligned", "set client_min_messages = warning;",
       "create function pg_temp.c6x_nombres(d text) returns text language sql as $q$ select coalesce(array_to_string(array(select distinct m[1] from regexp_matches(coalesce(d, ''), '(c6x_[a-z0-9_]+|\"[cC]6[xX][^\"]+\")', 'g') m order by 1), ','), '') $q$;"]
for nombre, sql in E:
    out.append("begin;")
    out.append(sql)
    out.append(f"""select '{nombre}' || ' | ' ||
       case when (select md5(coalesce(string_agg(t::text, E'\\n' order by t.orden, t.vista), '')) from public.fn_banco_control('hoy', array['v_banco_saldos']) t)
               = (select md5(coalesce(string_agg(t::text, E'\\n' order by t.orden, t.vista), '')) from public.zz_control_viejo('hoy', array['v_banco_saldos']) t)
            then 'IGUALES' else 'DISTINTAS' end || ' | nuevo: ' ||
       pg_temp.c6x_nombres((select c.detalle from public.fn_banco_control('hoy', array['v_banco_saldos']) c where c.vista = 'cuadre: protecciones del banco')) || ' | antes: ' ||
       pg_temp.c6x_nombres((select c.detalle from public.zz_control_viejo('hoy', array['v_banco_saldos']) c where c.vista = 'cuadre: protecciones del banco'));""")
    out.append("rollback;")
sys.stdout.write("\n".join(out) + "\n")
