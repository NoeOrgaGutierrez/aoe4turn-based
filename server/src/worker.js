// Servidor de salas (#230): un Cloudflare Worker que reparte cada sala a su Durable Object (`SalaDO`).
// La lógica está en `sala.js`; aquí solo se enruta, se guardan los datos y se reparten los mensajes por WebSocket
// (con la API de hibernación: la sala no gasta mientras nadie habla).
//
// Rutas (todas WebSocket):
//   /ws/nueva?prefijo=P      crea una sala con un código libre (el primer mensaje debe ser `crear`)
//   /ws/CODIGO?prefijo=P     unirse o volver a la sala CODIGO
// `prefijo` separa las salas de las previews (`pr-12`); vacío en `dev` y en la versión publicada.

import { Sala, generarCodigo, normalizarCodigo, prefijoValido } from "./sala.js";

const INTENTOS_CODIGO = 8;
/** Jugadas en cada clave `j:N`: con lo que puede pesar una, no llega a 128 KB. */
const JUGADAS_POR_CLAVE = 20;
/** Cada cuánto se vuelve a guardar `meta` por una jugada: solo cambia la hora de la última actividad. */
const META_CADA_MS = 60 * 60 * 1000;

const claveJugadas = (n) => `j:${String(n).padStart(6, "0")}`;

function nombreSala(prefijo, codigo) {
  return `${prefijo}:${codigo}`;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/" || url.pathname === "/salud") {
      return new Response("aoe4turn-based: servidor de salas\n", { headers: { "content-type": "text/plain; charset=utf-8" } });
    }
    const m = url.pathname.match(/^\/ws\/([A-Za-z]+)$/);
    if (!m) return new Response("No encontrado", { status: 404 });
    if (request.headers.get("Upgrade") !== "websocket") return new Response("Se espera un WebSocket", { status: 426 });
    const prefijo = url.searchParams.get("prefijo") ?? "";
    if (!prefijoValido(prefijo)) return new Response("Prefijo inválido", { status: 400 });

    if (m[1] === "nueva") {
      for (let i = 0; i < INTENTOS_CODIGO; i++) {
        const codigo = generarCodigo();
        const resp = await reenviar(env, request, prefijo, codigo, true);
        if (resp.status !== 409) return resp;
      }
      return new Response("No hay códigos libres", { status: 503 });
    }
    const codigo = normalizarCodigo(m[1]);
    if (!codigo) return new Response("Código inválido", { status: 400 });
    return reenviar(env, request, prefijo, codigo, false);
  },
};

function reenviar(env, request, prefijo, codigo, nueva) {
  const stub = env.SALAS.get(env.SALAS.idFromName(nombreSala(prefijo, codigo)));
  const url = new URL(request.url);
  url.searchParams.set("codigo", codigo);
  url.searchParams.set("prefijo", prefijo);
  url.searchParams.set("nueva", nueva ? "1" : "0");
  return stub.fetch(new Request(url.toString(), request));
}

/** Ficha secreta de un jugador (128 bits en hexadecimal). */
export function nuevaFicha() {
  const b = new Uint8Array(16);
  crypto.getRandomValues(b);
  return Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");
}

/**
 * Durable Object de una sala. `ctx` es el estado del objeto (storage, WebSockets) y `env` las variables del Worker.
 * Se guarda `meta` (todo menos los turnos cerrados) y cada turno cerrado en su clave `t:N`, para que ninguna clave crezca. Las
 * jugadas de las salas por bandos van en las claves `j:N`, de 20 en 20: cada una cuesta una sola escritura.
 */
export class SalaDO {
  constructor(ctx, env) {
    this.ctx = ctx;
    this.env = env;
    this.sala = null;
    this.guardados = 0; // turnos cerrados ya escritos
    this.jugadas = 0; // jugadas ya escritas
    this.meta = 0; // cuándo se guardó `meta`
  }

  async cargar() {
    if (this.sala !== null) return;
    const meta = await this.ctx.storage.get("meta");
    if (!meta) {
      this.sala = new Sala(null);
      return;
    }
    const turnos = [];
    for (let i = 1; i <= meta.cerrados; i++) turnos.push(await this.ctx.storage.get(`t:${i}`));
    const { cerrados, ...datos } = meta;
    datos.turnos = turnos;
    if (datos.bandos) {
      datos.jugadas = [...(await this.ctx.storage.list({ prefix: "j:" })).values()].flat();
      this.jugadas = datos.jugadas.length;
    }
    this.meta = datos.tocada;
    this.sala = new Sala(datos);
    this.guardados = cerrados;
  }

  async guardar() {
    const d = this.sala.datos;
    const nuevas = (d.jugadas?.length ?? 0) > this.jugadas;
    if (nuevas) {
      for (let n = Math.floor(this.jugadas / JUGADAS_POR_CLAVE); n * JUGADAS_POR_CLAVE < d.jugadas.length; n++) {
        await this.ctx.storage.put(claveJugadas(n), d.jugadas.slice(n * JUGADAS_POR_CLAVE, (n + 1) * JUGADAS_POR_CLAVE));
      }
      this.jugadas = d.jugadas.length;
      if (d.tocada - this.meta < META_CADA_MS) return;
    }
    this.meta = d.tocada;
    for (let i = this.guardados; i < d.turnos.length; i++) await this.ctx.storage.put(`t:${i + 1}`, d.turnos[i]);
    this.guardados = d.turnos.length;
    const { turnos, jugadas, ...meta } = d;
    meta.cerrados = d.turnos.length;
    await this.ctx.storage.put("meta", meta);
    await this.ctx.storage.setAlarm(Date.now() + 24 * 60 * 60 * 1000);
  }

  async fetch(request) {
    await this.cargar();
    const url = new URL(request.url);
    if (url.searchParams.get("nueva") === "1" && this.sala.creada) return new Response("Código ocupado", { status: 409 });
    // Una sala que no existe se acepta igual: el primer mensaje recibe `error {no_existe}` y el juego lo enseña.
    const par = new WebSocketPair();
    const [cliente, servidor] = Object.values(par);
    this.ctx.acceptWebSocket(servidor);
    servidor.serializeAttachment({ plaza: -1, codigo: url.searchParams.get("codigo"), prefijo: url.searchParams.get("prefijo") ?? "" });
    return new Response(null, { status: 101, webSocket: cliente });
  }

  conectados() {
    const c = Array(this.sala?.plazas ?? 2).fill(false);
    for (const ws of this.ctx.getWebSockets()) {
      const p = ws.deserializeAttachment()?.plaza ?? -1;
      if (p >= 0 && p < c.length) c[p] = true;
    }
    return c;
  }

  async webSocketMessage(ws, texto) {
    await this.cargar();
    let mensaje = null;
    try {
      mensaje = JSON.parse(typeof texto === "string" ? texto : new TextDecoder().decode(texto));
    } catch {
      mensaje = null;
    }
    const att = ws.deserializeAttachment() ?? { plaza: -1 };
    const res = this.sala.manejar(att.plaza, mensaje, {
      codigo: att.codigo,
      prefijo: att.prefijo,
      ahora: Date.now(),
      nuevaFicha,
      conectados: this.conectados(),
    });
    if (res.plaza !== att.plaza) ws.serializeAttachment({ ...att, plaza: res.plaza });
    if (res.cambiado) await this.guardar();
    this.repartir(ws, res.plaza, res.respuestas);
  }

  repartir(yo, plaza, respuestas) {
    const todos = this.ctx.getWebSockets();
    for (const r of respuestas) {
      const texto = JSON.stringify(r.msg);
      for (const ws of todos) {
        const p = ws === yo ? plaza : ws.deserializeAttachment()?.plaza ?? -1;
        const vale = r.para === "yo" ? ws === yo : r.para === "otro" ? p >= 0 && p !== plaza : p >= 0;
        if (vale) {
          try {
            ws.send(texto);
          } catch {
            // conexión ya cerrada
          }
        }
      }
    }
  }

  async webSocketClose(ws, code) {
    try {
      ws.close(code === 1005 || !code ? 1000 : code, "adiós");
    } catch {
      // ya cerrada
    }
    await this.cargar();
    const plaza = ws.deserializeAttachment()?.plaza ?? -1;
    if (plaza < 0) return;
    const c = this.conectados();
    // La que se cierra aún puede aparecer en la lista.
    if (!this.ctx.getWebSockets().some((o) => o !== ws && o.deserializeAttachment()?.plaza === plaza)) c[plaza] = false;
    this.repartir(ws, -1, [{ para: "todos", msg: { t: "presencia", conectados: c } }]);
  }

  async webSocketError(ws) {
    await this.webSocketClose(ws);
  }

  /** Cada día: borra la sala si lleva 30 días sin actividad. */
  async alarm() {
    await this.cargar();
    if (this.sala.creada && this.sala.caducada(Date.now())) {
      await this.ctx.storage.deleteAll();
      this.sala = new Sala(null);
      this.guardados = 0;
      this.jugadas = 0;
    } else if (this.sala.creada) {
      await this.ctx.storage.setAlarm(Date.now() + 24 * 60 * 60 * 1000);
    }
  }
}
