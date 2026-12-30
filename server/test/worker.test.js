// Tests del Durable Object y del enrutado (#230, parte 1) con un `ctx` de mentira: sin Cloudflare.
import { test } from "node:test";
import assert from "node:assert/strict";
import worker, { SalaDO, nuevaFicha } from "../src/worker.js";

class AlmacenFalso {
  constructor() {
    this.m = new Map();
    this.alarma = null;
  }
  async get(k) {
    return this.m.has(k) ? structuredClone(this.m.get(k)) : undefined;
  }
  async put(k, v) {
    this.m.set(k, structuredClone(v));
  }
  async list({ prefix }) {
    return new Map([...this.m].filter(([k]) => k.startsWith(prefix)).sort(([a], [b]) => (a < b ? -1 : 1)).map(([k, v]) => [k, structuredClone(v)]));
  }
  async deleteAll() {
    this.m.clear();
  }
  async setAlarm(t) {
    this.alarma = t;
  }
}

class WsFalso {
  constructor(codigo = "KMTRQ") {
    this.att = { plaza: -1, codigo, prefijo: "" };
    this.recibidos = [];
    this.abierto = true;
  }
  serializeAttachment(a) {
    this.att = structuredClone(a);
  }
  deserializeAttachment() {
    return structuredClone(this.att);
  }
  send(t) {
    if (!this.abierto) throw new Error("cerrado");
    this.recibidos.push(JSON.parse(t));
  }
  close() {
    this.abierto = false;
  }
  tipos() {
    return this.recibidos.map((m) => m.t);
  }
}

function objeto(almacen = new AlmacenFalso()) {
  const sockets = [];
  const ctx = { storage: almacen, getWebSockets: () => sockets.filter((s) => s.abierto) };
  return { obj: new SalaDO(ctx, {}), sockets, almacen };
}

async function enviar(obj, ws, m) {
  await obj.webSocketMessage(ws, JSON.stringify(m));
}

test("la ficha es aleatoria y de 32 cifras hexadecimales", () => {
  const a = nuevaFicha();
  assert.match(a, /^[0-9a-f]{32}$/);
  assert.notEqual(a, nuevaFicha());
});

test("una partida entera por el Durable Object: crear, unirse, turnos, guardar y volver tras dormir", async () => {
  const { obj, sockets, almacen } = objeto();
  const a = new WsFalso();
  const b = new WsFalso();
  sockets.push(a, b);
  await enviar(obj, a, { t: "crear", nombre: "Ana", version: "v1", semilla: 9 });
  assert.deepEqual(a.tipos(), ["creada", "sala"]);
  const fichaA = a.recibidos[0].ficha;
  await enviar(obj, b, { t: "unirse", nombre: "Luis", version: "v1" });
  assert.deepEqual(b.tipos(), ["unido", "sala", "presencia"]);
  assert.deepEqual(a.tipos().slice(2), ["entra", "presencia"]);
  assert.deepEqual(b.recibidos[2].conectados, [true, true]);

  await enviar(obj, a, { t: "ordenes", turno: 1, ordenes: ["a"], suma: "s" });
  await enviar(obj, b, { t: "ordenes", turno: 1, ordenes: ["b"], suma: "s" });
  const ta = a.recibidos.find((m) => m.t === "turno");
  const tb = b.recibidos.find((m) => m.t === "turno");
  assert.deepEqual(ta, tb);
  assert.deepEqual(ta.ordenes, [["a"], ["b"]]);
  assert.ok(a.recibidos.some((m) => m.t === "ha_terminado"));
  assert.ok(almacen.m.has("t:1"));
  assert.equal(almacen.m.get("meta").cerrados, 1);
  assert.ok(!("turnos" in almacen.m.get("meta")));
  assert.ok(almacen.alarma !== null);

  // B cierra el navegador: A ve que no está.
  b.abierto = false;
  await obj.webSocketClose(b, 1001);
  assert.deepEqual(a.recibidos.at(-1), { t: "presencia", conectados: [true, false] });

  // El objeto duerme (se pierde la memoria) y A vuelve con su ficha.
  const despierto = objeto(almacen);
  const a2 = new WsFalso();
  despierto.sockets.push(a2);
  await enviar(despierto.obj, a2, { t: "volver", ficha: fichaA });
  const sala = a2.recibidos.find((m) => m.t === "sala");
  assert.equal(sala.plaza, 0);
  assert.equal(sala.turno, 2);
  assert.deepEqual(sala.turnos, [{ turno: 1, ordenes: [["a"], ["b"]], fuera: [] }]);
  // Y el siguiente turno se guarda en su clave sin reescribir el anterior.
  await enviar(despierto.obj, a2, { t: "ordenes", turno: 2, ordenes: [], suma: "z" });
  assert.equal(almacen.m.get("meta").actual.ordenes[0].length, 0);
});

test("texto que no es JSON responde error y no guarda nada", async () => {
  const { obj, sockets, almacen } = objeto();
  const a = new WsFalso();
  sockets.push(a);
  await obj.webSocketMessage(a, "{no es json");
  assert.deepEqual(a.recibidos, [{ t: "error", motivo: "mensaje_invalido" }]);
  assert.equal(almacen.m.size, 0);
});

test("un mensaje para «otro» no le llega a quien aún no tiene plaza", async () => {
  const { obj, sockets } = objeto();
  const a = new WsFalso();
  const curioso = new WsFalso();
  const b = new WsFalso();
  sockets.push(a, curioso, b);
  await enviar(obj, a, { t: "crear", semilla: 1 });
  await enviar(obj, b, { t: "unirse" });
  await enviar(obj, a, { t: "ordenes", turno: 1, ordenes: [], suma: "s" });
  await enviar(obj, b, { t: "ordenes", turno: 1, ordenes: [], suma: "s" });
  assert.deepEqual(curioso.recibidos, []);
});

test("la alarma borra una sala caducada y mantiene una activa", async () => {
  const { obj, sockets, almacen } = objeto();
  const a = new WsFalso();
  sockets.push(a);
  await enviar(obj, a, { t: "crear", semilla: 1 });
  await obj.alarm();
  assert.ok(almacen.m.has("meta"));
  obj.sala.datos.tocada = 0;
  await obj.alarm();
  assert.equal(almacen.m.size, 0);
  assert.ok(!obj.sala.creada);
});

function envFalso(ocupados = 0) {
  const pedidos = [];
  let n = 0;
  return {
    pedidos,
    SALAS: {
      idFromName: (nombre) => nombre,
      get: (id) => ({
        fetch: async (req) => {
          pedidos.push({ id, url: new URL(req.url) });
          return new Response(null, { status: n++ < ocupados ? 409 : 200 });
        },
      }),
    },
  };
}
const ws = (ruta) => new Request(`https://srv.example${ruta}`, { headers: { Upgrade: "websocket" } });

test("enrutado: salud, 404, sin WebSocket, prefijo y código inválidos", async () => {
  const env = envFalso();
  assert.equal((await worker.fetch(new Request("https://srv.example/salud"), env)).status, 200);
  assert.equal((await worker.fetch(ws("/otra/cosa"), env)).status, 404);
  assert.equal((await worker.fetch(new Request("https://srv.example/ws/KMTRQ"), env)).status, 426);
  assert.equal((await worker.fetch(ws("/ws/KMTRQ?prefijo=MAL%20MAL"), env)).status, 400);
  assert.equal((await worker.fetch(ws("/ws/KMT"), env)).status, 400);
  assert.equal(env.pedidos.length, 0);
});

test("enrutado: el código va en mayúsculas y el prefijo separa las salas", async () => {
  const env = envFalso();
  await worker.fetch(ws("/ws/kmtrq?prefijo=pr-12"), env);
  assert.equal(env.pedidos[0].id, "pr-12:KMTRQ");
  assert.equal(env.pedidos[0].url.searchParams.get("nueva"), "0");
  await worker.fetch(ws("/ws/KMTRQ"), env);
  assert.equal(env.pedidos[1].id, ":KMTRQ");
});

test("sala nueva: si el código está ocupado se prueba otro", async () => {
  const env = envFalso(2);
  const r = await worker.fetch(ws("/ws/nueva?prefijo=dev"), env);
  assert.equal(r.status, 200);
  assert.equal(env.pedidos.length, 3);
  for (const p of env.pedidos) {
    assert.match(p.id, /^dev:[A-Z]{5}$/);
    assert.equal(p.url.searchParams.get("nueva"), "1");
  }
  const lleno = envFalso(99);
  assert.equal((await worker.fetch(ws("/ws/nueva"), lleno)).status, 503);
});

test("por bandos: las jugadas se guardan de 20 en 20 y siguen ahí tras dormir", async () => {
  const { obj, sockets, almacen } = objeto();
  const a = new WsFalso();
  const b = new WsFalso();
  sockets.push(a, b);
  await enviar(obj, a, { t: "crear", nombre: "Ana", version: "v1", semilla: 9, modo: "bandos" });
  await enviar(obj, b, { t: "unirse", nombre: "Luis", version: "v1", modo: "bandos" });
  let escrituras = 0;
  const put = almacen.put.bind(almacen);
  almacen.put = async (k, v) => (escrituras++, put(k, v));
  for (let i = 1; i <= 45; i++) await enviar(obj, a, { t: "jugada", id: i, j: { f: "fin" } });
  assert.equal(escrituras, 45, "una escritura por jugada");
  assert.deepEqual([...almacen.m.keys()].filter((k) => k.startsWith("j:")), ["j:000000", "j:000001", "j:000002"]);
  assert.ok(!("jugadas" in almacen.m.get("meta")));
  assert.equal(b.recibidos.filter((m) => m.t === "jugadas").length, 45);

  const despierto = objeto(almacen);
  const b2 = new WsFalso();
  despierto.sockets.push(b2);
  await enviar(despierto.obj, b2, { t: "volver", ficha: b.recibidos[0].ficha, desde: 0 });
  assert.equal(b2.recibidos.find((m) => m.t === "jugadas").lista.length, 45);
  await enviar(despierto.obj, b2, { t: "jugada", id: 1, j: { f: "fin" } });
  assert.equal(almacen.m.get("j:000002").length, 6);
});
