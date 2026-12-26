// Lógica de una sala de multijugador (#230, parte 1). JavaScript puro: sin nada de Cloudflare, para poder probarla
// con `node --test`. El Durable Object (`worker.js`) solo la envuelve: guarda `datos` y reparte los mensajes.
//
// Una sala tiene dos plazas: 0 = quien la crea (`player` en la simulación) y 1 = quien se une (`rival`).
// Por cada turno guarda las órdenes y la suma de control de cada plaza; cuando están las dos, el turno se cierra y se
// reparte a los dos (lockstep: cada navegador resuelve el turno por su cuenta). Ver docs/diseño/multijugador.md.

// Sin I, L ni O (se confunden con 1 y 0).
export const ALFABETO = "ABCDEFGHJKMNPQRSTUVWXYZ";
export const LARGO_CODIGO = 5;
export const MAX_NOMBRE = 20;
export const MAX_VERSION = 64;
export const MAX_SUMA = 128;
export const MAX_PREFIJO = 16;
/** Tamaño máximo (en caracteres de JSON) de las órdenes de un turno. */
export const MAX_ORDENES = 64 * 1024;
/** Una sala sin actividad durante este tiempo se borra. */
export const CADUCIDAD_MS = 30 * 24 * 60 * 60 * 1000;

const RE_CODIGO = new RegExp(`^[${ALFABETO}]{${LARGO_CODIGO}}$`);
const RE_PREFIJO = /^[a-z0-9-]{0,16}$/;

/** Código de sala aleatorio. `azar()` devuelve un número en [0, 1) (Math.random por defecto). */
export function generarCodigo(azar = Math.random) {
  let c = "";
  for (let i = 0; i < LARGO_CODIGO; i++) c += ALFABETO[Math.floor(azar() * ALFABETO.length)];
  return c;
}

/** Normaliza un código escrito por el jugador (minúsculas, espacios). Devuelve "" si no es válido. */
export function normalizarCodigo(texto) {
  const c = String(texto ?? "").trim().toUpperCase();
  return RE_CODIGO.test(c) ? c : "";
}

export function prefijoValido(p) {
  return typeof p === "string" && p.length <= MAX_PREFIJO && RE_PREFIJO.test(p);
}

function nombreLimpio(n, porDefecto) {
  const s = String(n ?? "").replace(/[\u0000-\u001f]/g, "").trim().slice(0, MAX_NOMBRE);
  return s || porDefecto;
}

/** Civilización elegida por un jugador; "" (la de por defecto) si no viene o no es un id. El juego comprueba que exista. */
function civLimpia(c) {
  return typeof c === "string" && /^[a-z_]{1,24}$/.test(c) ? c : "";
}

function error(motivo) {
  return { para: "yo", msg: { t: "error", motivo } };
}

export class Sala {
  /** `datos`: lo guardado (objeto plano) o null para una sala sin crear. */
  constructor(datos = null) {
    this.datos = datos;
  }

  get creada() {
    return this.datos !== null;
  }

  /** Plaza (0 o 1) de una ficha, o -1. */
  plazaDe(ficha) {
    if (!this.creada || typeof ficha !== "string" || ficha === "") return -1;
    return this.datos.fichas.indexOf(ficha);
  }

  /**
   * Procesa un mensaje de una conexión. `plaza` es la plaza ya asociada a la conexión (-1 si aún ninguna).
   * `ctx`: `{codigo, prefijo, ahora, nuevaFicha(), conectados: [bool, bool]}` (lo pone quien envuelve la sala).
   * Devuelve `{plaza, respuestas: [{para: "yo"|"todos"|"otro", msg}], cambiado}`; `plaza` es la de la conexión tras el
   * mensaje y `cambiado` dice si hay que guardar `datos`. Nunca lanza: lo inválido responde `error` sin cambiar nada.
   */
  manejar(plaza, mensaje, ctx) {
    const sin = (r) => ({ plaza, respuestas: [r], cambiado: false });
    if (mensaje === null || typeof mensaje !== "object" || Array.isArray(mensaje)) return sin(error("mensaje_invalido"));
    switch (mensaje.t) {
      case "crear": return this._crear(plaza, mensaje, ctx);
      case "unirse": return this._unirse(plaza, mensaje, ctx);
      case "volver": return this._volver(plaza, mensaje, ctx);
      case "ordenes": return this._ordenes(plaza, mensaje, ctx);
      case "rendirse": return this._rendirse(plaza, ctx);
      default: return sin(error("mensaje_desconocido"));
    }
  }

  _crear(plaza, m, ctx) {
    if (this.creada) return { plaza, respuestas: [error("codigo_ocupado")], cambiado: false };
    const version = String(m.version ?? "").slice(0, MAX_VERSION);
    const semilla = Number(m.semilla);
    if (!Number.isSafeInteger(semilla)) return { plaza, respuestas: [error("semilla_invalida")], cambiado: false };
    const ficha = ctx.nuevaFicha();
    this.datos = {
      codigo: ctx.codigo,
      prefijo: ctx.prefijo ?? "",
      version,
      semilla,
      nombres: [nombreLimpio(m.nombre, "Jugador 1"), null],
      civs: [civLimpia(m.civ), ""],
      fichas: [ficha, null],
      turno: 1,
      turnos: [],
      actual: { ordenes: [null, null], sumas: [null, null] },
      rendido: -1,
      creada: ctx.ahora,
      tocada: ctx.ahora,
    };
    const yo = 0;
    return {
      plaza: yo,
      respuestas: [{ para: "yo", msg: { t: "creada", codigo: ctx.codigo, ficha, plaza: yo } }, { para: "yo", msg: this.mensajeSala(yo, this._conectados(ctx, yo)) }],
      cambiado: true,
    };
  }

  _unirse(plaza, m, ctx) {
    if (!this.creada) return { plaza, respuestas: [error("no_existe")], cambiado: false };
    if (plaza >= 0) return { plaza, respuestas: [error("ya_en_la_sala")], cambiado: false };
    if (this.datos.fichas[1] !== null) return { plaza, respuestas: [error("llena")], cambiado: false };
    const ficha = ctx.nuevaFicha();
    this.datos.fichas[1] = ficha;
    this.datos.nombres[1] = nombreLimpio(m.nombre, "Jugador 2");
    this.datos.civs = [this.datos.civs?.[0] ?? "", civLimpia(m.civ)];
    this.datos.tocada = ctx.ahora;
    const yo = 1;
    const con = this._conectados(ctx, yo);
    return {
      plaza: yo,
      respuestas: [
        { para: "yo", msg: { t: "unido", ficha, plaza: yo } },
        { para: "yo", msg: this.mensajeSala(yo, con) },
        { para: "otro", msg: { t: "entra", nombre: this.datos.nombres[1], civ: this.datos.civs[1] } },
        { para: "todos", msg: { t: "presencia", conectados: con } },
      ],
      cambiado: true,
    };
  }

  _volver(plaza, m, ctx) {
    if (!this.creada) return { plaza, respuestas: [error("no_existe")], cambiado: false };
    const yo = this.plazaDe(m.ficha);
    if (yo < 0) return { plaza, respuestas: [error("ficha_invalida")], cambiado: false };
    const con = this._conectados(ctx, yo);
    return {
      plaza: yo,
      respuestas: [{ para: "yo", msg: this.mensajeSala(yo, con) }, { para: "todos", msg: { t: "presencia", conectados: con } }],
      cambiado: false,
    };
  }

  _ordenes(plaza, m, ctx) {
    const no = (motivo) => ({ plaza, respuestas: [error(motivo)], cambiado: false });
    if (!this.creada) return no("no_existe");
    if (plaza < 0) return no("sin_plaza");
    const d = this.datos;
    if (d.rendido >= 0) return no("terminada");
    if (d.fichas[1] === null) return no("esperando_rival");
    if (m.turno !== d.turno) return no("turno_equivocado");
    if (!Array.isArray(m.ordenes)) return no("ordenes_invalidas");
    if (JSON.stringify(m.ordenes).length > MAX_ORDENES) return no("ordenes_grandes");
    if (typeof m.suma !== "string" || m.suma === "" || m.suma.length > MAX_SUMA) return no("suma_invalida");
    if (d.actual.ordenes[plaza] !== null) {
      // La primera vale; repetirla (p. ej. al reconectar) no cambia nada.
      return { plaza, respuestas: [{ para: "yo", msg: { t: "recibidas", turno: d.turno } }], cambiado: false };
    }
    d.actual.ordenes[plaza] = m.ordenes;
    d.actual.sumas[plaza] = m.suma;
    d.tocada = ctx.ahora;
    const respuestas = [{ para: "yo", msg: { t: "recibidas", turno: d.turno } }, { para: "otro", msg: { t: "ha_terminado", turno: d.turno } }];
    if (d.actual.ordenes[0] !== null && d.actual.ordenes[1] !== null) {
      const cerrado = { turno: d.turno, ordenes: d.actual.ordenes, sumas: d.actual.sumas };
      d.turnos.push(cerrado);
      respuestas.push({ para: "todos", msg: { t: "turno", turno: cerrado.turno, ordenes: cerrado.ordenes } });
      if (cerrado.sumas[0] !== cerrado.sumas[1]) respuestas.push({ para: "todos", msg: { t: "desincronizado", turno: cerrado.turno } });
      d.turno += 1;
      d.actual = { ordenes: [null, null], sumas: [null, null] };
    }
    return { plaza, respuestas, cambiado: true };
  }

  _rendirse(plaza, ctx) {
    if (!this.creada) return { plaza, respuestas: [error("no_existe")], cambiado: false };
    if (plaza < 0) return { plaza, respuestas: [error("sin_plaza")], cambiado: false };
    if (this.datos.rendido >= 0) return { plaza, respuestas: [error("terminada")], cambiado: false };
    this.datos.rendido = plaza;
    this.datos.tocada = ctx.ahora;
    return { plaza, respuestas: [{ para: "todos", msg: { t: "rendido", plaza } }], cambiado: true };
  }

  /** Conectados contando ya la conexión de `yo` (quien envuelve la sala puede no haberla asociado aún). */
  _conectados(ctx, yo) {
    const c = Array.isArray(ctx.conectados) ? [!!ctx.conectados[0], !!ctx.conectados[1]] : [false, false];
    if (yo === 0 || yo === 1) c[yo] = true;
    return c;
  }

  /** Todo lo que un jugador necesita para reconstruir la partida. */
  mensajeSala(yo, conectados) {
    const d = this.datos;
    return {
      t: "sala",
      codigo: d.codigo,
      prefijo: d.prefijo,
      plaza: yo,
      semilla: d.semilla,
      version: d.version,
      nombres: d.nombres,
      civs: d.civs ?? ["", ""],
      conectados,
      turno: d.turno,
      turnos: d.turnos.map((t) => ({ turno: t.turno, ordenes: t.ordenes })),
      enviadas: d.actual.ordenes[yo] !== null,
      mias: d.actual.ordenes[yo],
      rendido: d.rendido,
    };
  }

  /** true si la sala lleva más de `CADUCIDAD_MS` sin actividad. */
  caducada(ahora) {
    return this.creada && ahora - this.datos.tocada > CADUCIDAD_MS;
  }
}
