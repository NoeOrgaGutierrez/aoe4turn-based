// Tests de la sala (#230, parte 1): `node --test` en server/, sin Cloudflare.
import { test } from "node:test";
import assert from "node:assert/strict";
import { Sala, generarCodigo, normalizarCodigo, prefijoValido, ALFABETO, CADUCIDAD_MS, MAX_ORDENES } from "../src/sala.js";

let fichas = 0;
function ctx(extra = {}) {
  return { codigo: "KMTRQ", prefijo: "", ahora: 1000, nuevaFicha: () => `ficha${++fichas}`, conectados: [false, false], ...extra };
}
const de = (res, t) => res.respuestas.filter((r) => r.msg.t === t);
const uno = (res, t) => {
  const l = de(res, t);
  assert.equal(l.length, 1, `se esperaba un mensaje ${t}: ${JSON.stringify(res.respuestas)}`);
  return l[0];
};

/** Sala creada por "Ana" con el amigo "Luis" ya dentro. */
function salaConDos() {
  const s = new Sala(null);
  const a = s.manejar(-1, { t: "crear", nombre: "Ana", version: "v1", semilla: 42, civ: "francia" }, ctx());
  const b = s.manejar(-1, { t: "unirse", nombre: "Luis", version: "v1", civ: "rus" }, ctx({ conectados: [true, false] }));
  return { s, fichaA: uno(a, "creada").msg.ficha, fichaB: uno(b, "unido").msg.ficha };
}

test("el código tiene 5 letras del alfabeto sin I, L ni O", () => {
  assert.ok(!/[ILO01]/.test(ALFABETO));
  for (let i = 0; i < 200; i++) assert.match(generarCodigo(), /^[A-Z]{5}$/);
  assert.ok(!generarCodigo().match(/[ILO]/));
  assert.equal(generarCodigo(() => 0), "AAAAA");
  assert.equal(generarCodigo(() => 0.9999), "ZZZZZ");
});

test("normalizar código acepta minúsculas y espacios y rechaza lo inválido", () => {
  assert.equal(normalizarCodigo(" kmtrq "), "KMTRQ");
  assert.equal(normalizarCodigo("KMTR"), "");
  assert.equal(normalizarCodigo("KMTRO"), ""); // O no está en el alfabeto
  assert.equal(normalizarCodigo(null), "");
  assert.ok(prefijoValido(""));
  assert.ok(prefijoValido("pr-265"));
  assert.ok(!prefijoValido("PR 1"));
  assert.ok(!prefijoValido("x".repeat(17)));
});

test("crear una sala da la plaza 0, una ficha y el estado de la sala", () => {
  const s = new Sala(null);
  const r = s.manejar(-1, { t: "crear", nombre: "Ana", version: "abc123", semilla: 7 }, ctx({ prefijo: "pr-3" }));
  assert.equal(r.plaza, 0);
  assert.ok(r.cambiado);
  const c = uno(r, "creada");
  assert.equal(c.para, "yo");
  assert.equal(c.msg.codigo, "KMTRQ");
  assert.ok(c.msg.ficha);
  const sala = uno(r, "sala").msg;
  assert.equal(sala.semilla, 7);
  assert.equal(sala.prefijo, "pr-3");
  assert.equal(sala.version, "abc123");
  assert.deepEqual(sala.nombres, ["Ana", null]);
  assert.deepEqual(sala.conectados, [true, false]);
  assert.equal(sala.turno, 1);
  assert.deepEqual(sala.turnos, []);
});

test("crear sobre una sala existente falla (código ocupado) y no la cambia", () => {
  const { s } = salaConDos();
  const antes = JSON.stringify(s.datos);
  const r = s.manejar(-1, { t: "crear", nombre: "X", semilla: 1 }, ctx());
  assert.equal(uno(r, "error").msg.motivo, "codigo_ocupado");
  assert.equal(JSON.stringify(s.datos), antes);
});

test("la semilla debe ser un entero", () => {
  const s = new Sala(null);
  assert.equal(uno(s.manejar(-1, { t: "crear", semilla: "hola" }, ctx()), "error").msg.motivo, "semilla_invalida");
  assert.ok(!s.creada);
});

test("unirse ocupa la plaza 1 y avisa al anfitrión", () => {
  const s = new Sala(null);
  s.manejar(-1, { t: "crear", nombre: "Ana", semilla: 1 }, ctx());
  const r = s.manejar(-1, { t: "unirse", nombre: "Luis" }, ctx({ conectados: [true, false] }));
  assert.equal(r.plaza, 1);
  assert.equal(uno(r, "unido").msg.plaza, 1);
  assert.equal(uno(r, "entra").para, "otro");
  assert.deepEqual(uno(r, "presencia").msg.conectados, [true, true]);
  assert.deepEqual(uno(r, "sala").msg.nombres, ["Ana", "Luis"]);
});

test("unirse a una sala que no existe o llena da error", () => {
  assert.equal(uno(new Sala(null).manejar(-1, { t: "unirse" }, ctx()), "error").msg.motivo, "no_existe");
  const { s } = salaConDos();
  const r = s.manejar(-1, { t: "unirse", nombre: "Tercero" }, ctx());
  assert.equal(uno(r, "error").msg.motivo, "llena");
  assert.equal(r.plaza, -1);
  assert.equal(s.datos.nombres[1], "Luis");
});

test("nombres vacíos o largos se limpian", () => {
  const s = new Sala(null);
  s.manejar(-1, { t: "crear", nombre: "   ", semilla: 1 }, ctx());
  s.manejar(-1, { t: "unirse", nombre: "x".repeat(50) + "\n" }, ctx());
  assert.equal(s.datos.nombres[0], "Jugador 1");
  assert.equal(s.datos.nombres[1].length, 20);
});

test("las órdenes de un turno se reparten cuando han llegado las de los dos", () => {
  const { s } = salaConDos();
  const ra = s.manejar(0, { t: "ordenes", turno: 1, ordenes: [{ f: "order_move", a: [[1], [3, 4]] }], suma: "aaa" }, ctx());
  assert.equal(uno(ra, "recibidas").para, "yo");
  assert.equal(uno(ra, "ha_terminado").para, "otro");
  assert.equal(de(ra, "turno").length, 0);
  const rb = s.manejar(1, { t: "ordenes", turno: 1, ordenes: [], suma: "aaa" }, ctx());
  const t = uno(rb, "turno");
  assert.equal(t.para, "todos");
  assert.equal(t.msg.turno, 1);
  assert.deepEqual(t.msg.ordenes, [[{ f: "order_move", a: [[1], [3, 4]] }], []]);
  assert.equal(de(rb, "desincronizado").length, 0);
  assert.equal(s.datos.turno, 2);
});

test("el orden de llegada no cambia el reparto (siempre [plaza 0, plaza 1])", () => {
  const { s } = salaConDos();
  s.manejar(1, { t: "ordenes", turno: 1, ordenes: ["b"], suma: "x" }, ctx());
  const r = s.manejar(0, { t: "ordenes", turno: 1, ordenes: ["a"], suma: "x" }, ctx());
  assert.deepEqual(uno(r, "turno").msg.ordenes, [["a"], ["b"]]);
});

test("mientras falte alguien se pueden cambiar las órdenes (valen las últimas)", () => {
  const { s } = salaConDos();
  s.manejar(0, { t: "ordenes", turno: 1, ordenes: ["a"], suma: "x" }, ctx());
  assert.ok(!s.manejar(0, { t: "ordenes", turno: 1, ordenes: ["a"], suma: "x" }, ctx()).cambiado, "repetirlas no cambia nada");
  const r = s.manejar(0, { t: "ordenes", turno: 1, ordenes: ["a", "b"], suma: "x" }, ctx());
  assert.ok(r.cambiado);
  assert.equal(uno(r, "recibidas").msg.turno, 1);
  assert.equal(r.respuestas.length, 1, "a los demás no se les avisa otra vez");
  assert.deepEqual(uno(s.manejar(1, { t: "ordenes", turno: 1, ordenes: [], suma: "x" }, ctx()), "turno").msg.ordenes, [["a", "b"], []]);
  const tarde = s.manejar(0, { t: "ordenes", turno: 1, ordenes: ["a", "b", "c"], suma: "x" }, ctx());
  assert.equal(uno(tarde, "error").msg.motivo, "turno_equivocado");
  assert.deepEqual(s.datos.turnos[0].ordenes[0], ["a", "b"], "el turno cerrado ya no cambia");
  assert.equal(s.datos.actual.ordenes[0], null, "ni entra en el siguiente");
});

test("órdenes de otro turno, sin plaza, sin rival o mal formadas se rechazan", () => {
  const { s } = salaConDos();
  const motivo = (plaza, m) => uno(s.manejar(plaza, m, ctx()), "error").msg.motivo;
  assert.equal(motivo(0, { t: "ordenes", turno: 2, ordenes: [], suma: "x" }), "turno_equivocado");
  assert.equal(motivo(-1, { t: "ordenes", turno: 1, ordenes: [], suma: "x" }), "sin_plaza");
  assert.equal(motivo(0, { t: "ordenes", turno: 1, ordenes: "no", suma: "x" }), "ordenes_invalidas");
  assert.equal(motivo(0, { t: "ordenes", turno: 1, ordenes: [], suma: "" }), "suma_invalida");
  assert.equal(motivo(0, { t: "ordenes", turno: 1, ordenes: ["x".repeat(MAX_ORDENES)], suma: "x" }), "ordenes_grandes");
  const sola = new Sala(null);
  sola.manejar(-1, { t: "crear", semilla: 1 }, ctx());
  assert.equal(uno(sola.manejar(0, { t: "ordenes", turno: 1, ordenes: [], suma: "x" }, ctx()), "error").msg.motivo, "esperando_rival");
  assert.equal(s.datos.turno, 1);
});

test("mensajes basura responden error sin lanzar", () => {
  const { s } = salaConDos();
  for (const m of [null, 3, "hola", [], { t: "nada" }, {}]) {
    const r = s.manejar(0, m, ctx());
    assert.equal(r.respuestas[0].msg.t, "error");
    assert.ok(!r.cambiado);
  }
});

test("dos sumas de control distintas avisan de la desincronización", () => {
  const { s } = salaConDos();
  s.manejar(0, { t: "ordenes", turno: 1, ordenes: [], suma: "aaa" }, ctx());
  const r = s.manejar(1, { t: "ordenes", turno: 1, ordenes: [], suma: "bbb" }, ctx());
  const d = uno(r, "desincronizado");
  assert.equal(d.para, "todos");
  assert.equal(d.msg.turno, 1);
});

test("rendirse termina la sala para los dos", () => {
  const { s } = salaConDos();
  const r = s.manejar(1, { t: "rendirse" }, ctx());
  assert.equal(uno(r, "rendido").msg.plaza, 1);
  assert.equal(uno(r, "rendido").para, "todos");
  assert.equal(uno(s.manejar(0, { t: "ordenes", turno: 1, ordenes: [], suma: "x" }, ctx()), "error").msg.motivo, "terminada");
  assert.equal(uno(s.manejar(0, { t: "rendirse" }, ctx()), "error").msg.motivo, "terminada");
});

test("volver con la ficha recupera la plaza, los turnos cerrados y las órdenes ya enviadas", () => {
  const { s, fichaA, fichaB } = salaConDos();
  s.manejar(0, { t: "ordenes", turno: 1, ordenes: ["a1"], suma: "x" }, ctx());
  s.manejar(1, { t: "ordenes", turno: 1, ordenes: ["b1"], suma: "x" }, ctx());
  s.manejar(1, { t: "ordenes", turno: 2, ordenes: ["b2"], suma: "y" }, ctx());
  // Se guarda y se vuelve a cargar (como el Durable Object tras dormir).
  const otra = new Sala(JSON.parse(JSON.stringify(s.datos)));
  const rb = otra.manejar(-1, { t: "volver", ficha: fichaB }, ctx({ conectados: [true, false] }));
  assert.equal(rb.plaza, 1);
  const sb = uno(rb, "sala").msg;
  assert.equal(sb.turno, 2);
  assert.deepEqual(sb.turnos, [{ turno: 1, ordenes: [["a1"], ["b1"]], fuera: [] }]);
  assert.ok(sb.enviadas);
  assert.deepEqual(sb.mias, ["b2"]);
  assert.deepEqual(uno(rb, "presencia").msg.conectados, [true, true]);
  const sa = uno(otra.manejar(-1, { t: "volver", ficha: fichaA }, ctx()), "sala").msg;
  assert.equal(sa.plaza, 0);
  assert.ok(!sa.enviadas);
  assert.equal(sa.mias, null);
});

test("una ficha falsa no da plaza", () => {
  const { s } = salaConDos();
  const r = s.manejar(-1, { t: "volver", ficha: "inventada" }, ctx());
  assert.equal(uno(r, "error").msg.motivo, "ficha_invalida");
  assert.equal(r.plaza, -1);
  assert.equal(uno(new Sala(null).manejar(-1, { t: "volver", ficha: "x" }, ctx()), "error").msg.motivo, "no_existe");
});

test("partida por correspondencia: muchos turnos con días de diferencia", () => {
  const { s } = salaConDos();
  let ahora = 1000;
  for (let n = 1; n <= 30; n++) {
    ahora += 24 * 60 * 60 * 1000;
    s.manejar(0, { t: "ordenes", turno: n, ordenes: [n], suma: `s${n}` }, ctx({ ahora }));
    ahora += 60 * 60 * 1000;
    s.manejar(1, { t: "ordenes", turno: n, ordenes: [-n], suma: `s${n}` }, ctx({ ahora }));
  }
  assert.equal(s.datos.turno, 31);
  assert.equal(s.datos.turnos.length, 30);
  assert.ok(!s.caducada(ahora + CADUCIDAD_MS - 1));
  assert.ok(s.caducada(ahora + CADUCIDAD_MS + 1));
});

test("cada jugador elige su civilización y los dos reciben las dos", () => {
  const { s, fichaA } = salaConDos();
  const vuelta = s.manejar(-1, { t: "volver", ficha: fichaA }, ctx());
  assert.deepEqual(uno(vuelta, "sala").msg.civs, ["francia", "rus"]);
  const otra = new Sala(null).manejar(-1, { t: "crear", nombre: "Ana", version: "v1", semilla: 1, civ: "<b>" }, ctx());
  assert.deepEqual(uno(otra, "sala").msg.civs, ["", ""]); // lo que no es un id se ignora
});

/** Sala de tres personas y una máquina: Ana, Luis y Eva. */
function salaConTres() {
  const s = new Sala(null);
  const mesa = { jugadores: [{ ai: "" }, { ai: "normal" }, { ai: "" }, { ai: "" }], mapa: "arena", tam: 72 };
  s.manejar(-1, { t: "crear", nombre: "Ana", version: "v1", semilla: 42, plazas: 3, mesa, color: "#3359cc" }, ctx());
  s.manejar(-1, { t: "unirse", nombre: "Luis" }, ctx());
  return { s, mesa };
}

test("una sala de tres espera a las tres personas y reparte la mesa", () => {
  const { s, mesa } = salaConTres();
  assert.equal(uno(s.manejar(0, { t: "ordenes", turno: 1, ordenes: [], suma: "x" }, ctx()), "error").msg.motivo, "esperando_rival");
  const r = s.manejar(-1, { t: "unirse", nombre: "Eva", color: "rojo" }, ctx({ conectados: [true, true] }));
  assert.equal(r.plaza, 2);
  const sala = uno(r, "sala").msg;
  assert.deepEqual(sala.nombres, ["Ana", "Luis", "Eva"]);
  assert.deepEqual(sala.mesa, mesa);
  assert.deepEqual(sala.colores, ["#3359cc", "", ""]);
  assert.deepEqual(sala.conectados, [true, true, true]);
  assert.equal(uno(r, "entra").msg.plaza, 2);
  assert.equal(uno(s.manejar(-1, { t: "unirse", nombre: "Otro" }, ctx()), "error").msg.motivo, "llena");
});

test("el turno se cierra con las órdenes de todos y quien se rinde deja de contar", () => {
  const { s } = salaConTres();
  s.manejar(-1, { t: "unirse", nombre: "Eva" }, ctx());
  const manda = (plaza, turno, suma = "igual") => s.manejar(plaza, { t: "ordenes", turno, ordenes: [{ f: `o${plaza}`, a: [] }], suma }, ctx());
  manda(0, 1);
  assert.equal(de(manda(1, 1), "turno").length, 0);
  const cierre = uno(manda(2, 1), "turno").msg;
  assert.deepEqual(cierre.ordenes.map((o) => o[0].f), ["o0", "o1", "o2"]);
  assert.deepEqual(cierre.fuera, []);
  manda(0, 2);
  manda(1, 2);
  const r = s.manejar(2, { t: "rendirse" }, ctx()); // la que faltaba se va: el turno se cierra sin ella
  assert.equal(uno(r, "rendido").msg.plaza, 2);
  assert.deepEqual(uno(r, "turno").msg.fuera, [2]);
  assert.deepEqual(uno(r, "turno").msg.ordenes[2], []);
  assert.equal(uno(manda(2, 3), "error").msg.motivo, "terminada");
  manda(0, 3);
  assert.equal(de(manda(1, 3, "distinta"), "desincronizado").length, 1);
});

test("con `espera` la sala no empieza hasta que lo dice el anfitrión, y antes se eligen los equipos", () => {
  const s = new Sala(null);
  const mesa = { jugadores: [{ ai: "", team: 1 }, { ai: "easy", team: 2 }, { ai: "", team: 3 }, { ai: "", team: 4 }] };
  s.manejar(-1, { t: "crear", nombre: "Ana", semilla: 1, plazas: 3, espera: true, mesa }, ctx());
  s.manejar(-1, { t: "unirse", nombre: "Luis" }, ctx());
  const r = s.manejar(-1, { t: "unirse", nombre: "Eva" }, ctx());
  assert.equal(uno(r, "sala").msg.espera, true);
  assert.ok(!s.completa, "están todos, pero falta la salida");
  assert.equal(uno(s.manejar(0, { t: "ordenes", turno: 1, ordenes: [], suma: "a" }, ctx()), "error").msg.motivo, "esperando_rival");

  const equipos = () => s.datos.mesa.jugadores.map((j) => j.team);
  const c = s.manejar(0, { t: "equipo", sitio: 1, equipo: 1 }, ctx());
  assert.ok(c.cambiado);
  assert.equal(uno(c, "mesa").para, "todos");
  assert.equal(uno(c, "mesa").msg.mesa.jugadores[1].team, 1);
  s.manejar(1, { t: "equipo", sitio: 2, equipo: 5 }, ctx()); // Luis, el suyo
  assert.deepEqual(equipos(), [1, 1, 5, 4]);
  assert.equal(uno(s.manejar(1, { t: "equipo", sitio: 3, equipo: 5 }, ctx()), "error").msg.motivo, "sin_plaza");
  assert.equal(uno(s.manejar(-1, { t: "equipo", sitio: 3, equipo: 5 }, ctx()), "error").msg.motivo, "sin_plaza");
  for (const [sitio, equipo] of [[9, 1], [-1, 1], [0, 0], [0, 9], [0, "2"], [0.5, 1]]) {
    assert.equal(uno(s.manejar(0, { t: "equipo", sitio, equipo }, ctx()), "error").msg.motivo, "mensaje_invalido");
  }
  assert.deepEqual(equipos(), [1, 1, 5, 4]);

  assert.equal(uno(s.manejar(1, { t: "empezar" }, ctx()), "error").msg.motivo, "sin_plaza");
  assert.equal(uno(s.manejar(0, { t: "empezar" }, ctx()), "empieza").msg.plazas, 3);
  assert.ok(s.completa);
  assert.ok(!s.manejar(0, { t: "equipo", sitio: 1, equipo: 2 }, ctx()).cambiado, "ya empezada, no se cambian");
});

test("plazas y mesa fuera de rango se rechazan", () => {
  for (const plazas of [1, 9, 2.5, "x"]) {
    assert.equal(uno(new Sala(null).manejar(-1, { t: "crear", semilla: 1, plazas }, ctx()), "error").msg.motivo, "plazas_invalidas");
  }
  const mesa = { texto: "x".repeat(5000) };
  assert.equal(uno(new Sala(null).manejar(-1, { t: "crear", semilla: 1, mesa }, ctx()), "error").msg.motivo, "mesa_invalida");
});

test("el anfitrión empieza sin esperar a los sitios libres", () => {
  const s = new Sala(null);
  s.manejar(-1, { t: "crear", nombre: "Ana", semilla: 1, plazas: 4 }, ctx());
  assert.equal(uno(s.manejar(0, { t: "empezar" }, ctx()), "error").msg.motivo, "esperando_rival");
  s.manejar(-1, { t: "unirse", nombre: "Luis" }, ctx());
  assert.equal(uno(s.manejar(1, { t: "empezar" }, ctx()), "error").msg.motivo, "sin_plaza");
  const r = s.manejar(0, { t: "empezar" }, ctx());
  assert.deepEqual(uno(r, "empieza"), { para: "todos", msg: { t: "empieza", plazas: 2 } });
  assert.deepEqual(s.datos.nombres, ["Ana", "Luis"]);
  assert.equal(uno(s.manejar(-1, { t: "unirse", nombre: "Eva" }, ctx()), "error").msg.motivo, "llena");
  assert.equal(de(s.manejar(0, { t: "ordenes", turno: 1, ordenes: [], suma: "x" }, ctx()), "recibidas").length, 1);
});

test("a quien ha perdido su base ya no se le espera, lo diga quien lo diga", () => {
  const { s } = salaConTres();
  s.manejar(-1, { t: "unirse", nombre: "Eva" }, ctx());
  for (const p of [0, 1]) s.manejar(p, { t: "ordenes", turno: 1, ordenes: [], suma: "x" }, ctx());
  const r = s.manejar(0, { t: "eliminado", plaza: 2 }, ctx());
  assert.deepEqual(uno(r, "turno").msg.fuera, [2]);
  assert.deepEqual(s.manejar(1, { t: "eliminado", plaza: 2 }, ctx()).respuestas, []);
  assert.equal(uno(s.manejar(1, { t: "eliminado", plaza: 9 }, ctx()), "error").msg.motivo, "mensaje_invalido");
});

// --- Salas por bandos: el servidor numera las jugadas y las reparte ---

function salaPorBandos() {
  const s = new Sala(null);
  const a = s.manejar(-1, { t: "crear", nombre: "Ana", version: "v1", semilla: 42, modo: "bandos" }, ctx());
  const b = s.manejar(-1, { t: "unirse", nombre: "Luis", version: "v1", modo: "bandos" }, ctx({ conectados: [true, false] }));
  return { s, fichaA: uno(a, "creada").msg.ficha, fichaB: uno(b, "unido").msg.ficha };
}
const orden = (n) => ({ f: "order_explore", a: [[n]], v: 0 });

test("por bandos: cada jugada recibe su número y le llega a todos al momento, también a quien la manda", () => {
  const { s } = salaPorBandos();
  const r1 = s.manejar(1, { t: "jugada", id: 1, j: orden(1) }, ctx());
  assert.deepEqual(uno(r1, "jugadas"), { para: "todos", msg: { t: "jugadas", desde: 0, lista: [[1, 1, orden(1)]], total: 1 } });
  const r2 = s.manejar(0, { t: "jugada", id: 1, j: orden(2) }, ctx());
  assert.equal(uno(r2, "jugadas").msg.desde, 1);
  assert.ok(r2.cambiado);
});

test("por bandos: una jugada repetida no entra dos veces", () => {
  const { s } = salaPorBandos();
  s.manejar(0, { t: "jugada", id: 1, j: orden(1) }, ctx());
  const r = s.manejar(0, { t: "jugada", id: 1, j: orden(1) }, ctx());
  assert.deepEqual(r.respuestas, []);
  assert.equal(s.datos.jugadas.length, 1);
  assert.equal(new Sala(structuredClone(s.datos)).ultimaDe(0), 1, "tras dormir también lo sabe");
});

test("por bandos: volver da solo las jugadas que faltan, en trozos", () => {
  const { s, fichaA } = salaPorBandos();
  for (let i = 1; i <= 1100; i++) s.manejar(1, { t: "jugada", id: i, j: orden(i) }, ctx());
  const r = s.manejar(-1, { t: "volver", ficha: fichaA, desde: 50 }, ctx());
  assert.equal(uno(r, "sala").msg.bandos, true);
  assert.equal(uno(r, "sala").msg.ultima, 0);
  const trozos = de(r, "jugadas").map((x) => x.msg);
  assert.deepEqual(trozos.map((t) => [t.desde, t.lista.length]), [[50, 500], [550, 500], [1050, 50]]);
  assert.equal(de(s.manejar(-1, { t: "volver", ficha: fichaA, desde: 1100 }, ctx()), "jugadas")[0].msg.lista.length, 0);
  assert.equal(de(s.manejar(-1, { t: "volver", ficha: fichaA, desde: 9999 }, ctx()), "jugadas")[0].msg.desde, 0, "una copia que no cuadra: desde el principio");
});

test("por bandos: lo que no vale se rechaza, y no se mezcla con las salas de antes", () => {
  const { s } = salaPorBandos();
  const motivo = (r) => uno(r, "error").msg.motivo;
  assert.equal(motivo(s.manejar(-1, { t: "jugada", id: 1, j: orden(1) }, ctx())), "sin_plaza");
  for (const m of [{ id: 0, j: {} }, { id: 1.5, j: {} }, { id: 1, j: [] }, { id: 1, j: null }, { id: "1", j: {} }]) {
    assert.equal(motivo(s.manejar(0, { t: "jugada", ...m }, ctx())), "jugada_invalida");
  }
  assert.equal(motivo(s.manejar(0, { t: "jugada", id: 1, j: { f: "x".repeat(6000) } }, ctx())), "jugada_grande");
  assert.equal(motivo(s.manejar(0, { t: "ordenes", turno: 1, ordenes: [], suma: "x" }, ctx())), "otra_version");
  assert.equal(motivo(salaConDos().s.manejar(0, { t: "jugada", id: 1, j: orden(1) }, ctx())), "otra_version");
  const nueva = new Sala(null);
  nueva.manejar(-1, { t: "crear", nombre: "Ana", semilla: 1, modo: "bandos" }, ctx());
  assert.equal(motivo(nueva.manejar(0, { t: "jugada", id: 1, j: orden(1) }, ctx())), "esperando_rival");
  assert.equal(motivo(nueva.manejar(-1, { t: "unirse", nombre: "Luis" }, ctx())), "otra_version");
});
