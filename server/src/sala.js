// Lógica de una sala de multijugador (#230, parte 1). JavaScript puro: sin nada de Cloudflare, para poder probarla
// con `node --test`. El Durable Object (`worker.js`) solo la envuelve: guarda `datos` y reparte los mensajes.
//
// Una sala tiene de 2 a 8 plazas, una por persona: 0 = quien la crea y las demás, por orden de llegada. La partida
// (qué bandos lleva la máquina, colores, mapa) va en `mesa`, que el servidor guarda y reparte sin mirarla.
// Por cada turno guarda las órdenes y la suma de control de cada plaza; cuando están las de todos los que siguen, el turno
// se cierra y se reparte (lockstep: cada navegador resuelve el turno por su cuenta). Ver docs/diseño/multijugador.md.
//
// Las salas creadas con `modo: "bandos"` (las tropas van por orden) no tienen turnos en el servidor: numera cada jugada (una
// orden, «he terminado» o rendirse) en el orden en que llega y la reparte al momento. Los navegadores aplican la misma lista.

// Sin I, L ni O (se confunden con 1 y 0).
export const ALFABETO = "ABCDEFGHJKMNPQRSTUVWXYZ";
export const LARGO_CODIGO = 5;
export const MAX_NOMBRE = 20;
export const MAX_VERSION = 64;
export const MAX_SUMA = 128;
export const MAX_PREFIJO = 16;
/** Tamaño máximo (en caracteres de JSON) de las órdenes de un turno. */
export const MAX_ORDENES = 64 * 1024;
export const MAX_PLAZAS = 8;
/** Tamaño máximo (en caracteres de JSON) de `mesa`. */
export const MAX_MESA = 4 * 1024;
/** Tamaño máximo (en caracteres de JSON) de una jugada, y cuántas caben en una partida. */
export const MAX_JUGADA = 5 * 1024;
export const MAX_JUGADAS = 200000;
/** Jugadas por mensaje al ponerse al día. */
export const TROZO_JUGADAS = 500;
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

function colorLimpio(c) {
  return typeof c === "string" && /^#[0-9a-f]{6}$/.test(c) ? c : "";
}

const vacias = (n, valor = null) => Array(n).fill(valor);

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

  get plazas() {
    return this.creada ? this.datos.fichas.length : 2;
  }

  /** ¿Juega ya? Han entrado todos y, si la sala se creó con `espera`, el anfitrión le ha dado a empezar. */
  get completa() {
    return this.creada && !this.datos.espera && this.datos.fichas.every((f) => f !== null);
  }

  /** Plazas que se han rendido o han caído (las salas de antes no lo guardan). */
  get fuera() {
    return this.datos.fuera ?? [];
  }

  /** Plaza de una ficha, o -1. */
  plazaDe(ficha) {
    if (!this.creada || typeof ficha !== "string" || ficha === "") return -1;
    return this.datos.fichas.indexOf(ficha);
  }

  /**
   * Procesa un mensaje de una conexión. `plaza` es la plaza ya asociada a la conexión (-1 si aún ninguna).
   * `ctx`: `{codigo, prefijo, ahora, nuevaFicha(), conectados: [bool por plaza]}` (lo pone quien envuelve la sala).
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
      case "jugada": return this._jugada(plaza, mensaje, ctx);
      case "rendirse": return this._rendirse(plaza, ctx);
      case "empezar": return this._empezar(plaza, ctx);
      case "equipo": return this._equipo(plaza, mensaje, ctx);
      case "eliminado": return this._eliminado(plaza, mensaje);
      default: return sin(error("mensaje_desconocido"));
    }
  }

  _crear(plaza, m, ctx) {
    if (this.creada) return { plaza, respuestas: [error("codigo_ocupado")], cambiado: false };
    const version = String(m.version ?? "").slice(0, MAX_VERSION);
    const semilla = Number(m.semilla);
    if (!Number.isSafeInteger(semilla)) return { plaza, respuestas: [error("semilla_invalida")], cambiado: false };
    const n = m.plazas === undefined ? 2 : Number(m.plazas);
    if (!Number.isInteger(n) || n < 2 || n > MAX_PLAZAS) return { plaza, respuestas: [error("plazas_invalidas")], cambiado: false };
    const mesa = m.mesa !== null && typeof m.mesa === "object" && !Array.isArray(m.mesa) ? m.mesa : null;
    if (mesa !== null && JSON.stringify(mesa).length > MAX_MESA) return { plaza, respuestas: [error("mesa_invalida")], cambiado: false };
    const ficha = ctx.nuevaFicha();
    this.datos = {
      codigo: ctx.codigo,
      prefijo: ctx.prefijo ?? "",
      version,
      semilla,
      mesa,
      espera: m.espera === true,
      nombres: [nombreLimpio(m.nombre, "Jugador 1"), ...vacias(n - 1)],
      civs: [civLimpia(m.civ), ...vacias(n - 1, "")],
      colores: [colorLimpio(m.color), ...vacias(n - 1, "")],
      fichas: [ficha, ...vacias(n - 1)],
      fuera: [],
      turno: 1,
      turnos: [],
      actual: { ordenes: vacias(n), sumas: vacias(n) },
      rendido: -1,
      creada: ctx.ahora,
      tocada: ctx.ahora,
    };
    if (m.modo === "bandos") {
      this.datos.bandos = true;
      this.datos.jugadas = [];
    }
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
    if (this.datos.bandos && m.modo !== "bandos") return { plaza, respuestas: [error("otra_version")], cambiado: false };
    const yo = this.datos.fichas.indexOf(null);
    if (yo < 0) return { plaza, respuestas: [error("llena")], cambiado: false };
    const ficha = ctx.nuevaFicha();
    this.datos.fichas[yo] = ficha;
    this.datos.nombres[yo] = nombreLimpio(m.nombre, `Jugador ${yo + 1}`);
    this.datos.civs ??= vacias(this.plazas, "");
    this.datos.civs[yo] = civLimpia(m.civ);
    this.datos.colores ??= vacias(this.plazas, "");
    this.datos.colores[yo] = colorLimpio(m.color);
    this.datos.tocada = ctx.ahora;
    const con = this._conectados(ctx, yo);
    return {
      plaza: yo,
      respuestas: [
        { para: "yo", msg: { t: "unido", ficha, plaza: yo } },
        { para: "yo", msg: this.mensajeSala(yo, con) },
        { para: "otro", msg: { t: "entra", plaza: yo, nombre: this.datos.nombres[yo], civ: this.datos.civs[yo], color: this.datos.colores[yo] } },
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
      respuestas: [
        { para: "yo", msg: this.mensajeSala(yo, con) },
        ...this._atrasadas(m.desde),
        { para: "todos", msg: { t: "presencia", conectados: con } },
      ],
      cambiado: false,
    };
  }

  /** Las jugadas desde la número `desde`, en trozos. Siempre hay al menos uno, aunque vaya vacío: dice que ya está al día. */
  _atrasadas(desde) {
    if (!this.datos.bandos) return [];
    const todas = this.datos.jugadas;
    const out = [];
    let i = Number.isInteger(desde) && desde >= 0 && desde <= todas.length ? desde : 0;
    do {
      const lista = todas.slice(i, i + TROZO_JUGADAS);
      out.push({ para: "yo", msg: { t: "jugadas", desde: i, lista, total: todas.length } });
      i += TROZO_JUGADAS;
    } while (i < todas.length);
    return out;
  }

  /**
   * `jugada {id, j}`: se numera y se reparte a todos, también a quien la manda, que así sabe en qué puesto ha quedado. `id` crece
   * de uno en uno en cada plaza: una repetida (se cortó la conexión sin saber si llegó) no entra dos veces.
   */
  _jugada(plaza, m, ctx) {
    const no = (motivo) => ({ plaza, respuestas: [error(motivo)], cambiado: false });
    if (!this.creada) return no("no_existe");
    if (plaza < 0) return no("sin_plaza");
    const d = this.datos;
    if (!d.bandos) return no("otra_version");
    if (!this.completa) return no("esperando_rival");
    if (!Number.isSafeInteger(m.id) || m.id < 1 || m.j === null || typeof m.j !== "object" || Array.isArray(m.j)) return no("jugada_invalida");
    if (JSON.stringify(m.j).length > MAX_JUGADA || d.jugadas.length >= MAX_JUGADAS) return no("jugada_grande");
    if (m.id <= this.ultimaDe(plaza)) return { plaza, respuestas: [], cambiado: false };
    const jugada = [plaza, m.id, m.j];
    d.jugadas.push(jugada);
    this._ultimas[plaza] = m.id;
    d.tocada = ctx.ahora;
    return { plaza, respuestas: [{ para: "todos", msg: { t: "jugadas", desde: d.jugadas.length - 1, lista: [jugada], total: d.jugadas.length } }], cambiado: true };
  }

  /** `id` de la última jugada de esa plaza (0 = ninguna). */
  ultimaDe(plaza) {
    if (!this._ultimas) {
      this._ultimas = vacias(this.plazas, 0);
      for (const [p, id] of this.datos.jugadas ?? []) this._ultimas[p] = Math.max(this._ultimas[p], id);
    }
    return this._ultimas[plaza] ?? 0;
  }

  _ordenes(plaza, m, ctx) {
    const no = (motivo) => ({ plaza, respuestas: [error(motivo)], cambiado: false });
    if (!this.creada) return no("no_existe");
    if (plaza < 0) return no("sin_plaza");
    const d = this.datos;
    if (d.bandos) return no("otra_version");
    if (d.rendido >= 0) return no("terminada");
    if (!this.completa) return no("esperando_rival");
    if (this.fuera.includes(plaza)) return no("terminada");
    if (m.turno !== d.turno) return no("turno_equivocado");
    if (!Array.isArray(m.ordenes)) return no("ordenes_invalidas");
    if (JSON.stringify(m.ordenes).length > MAX_ORDENES) return no("ordenes_grandes");
    if (typeof m.suma !== "string" || m.suma === "" || m.suma.length > MAX_SUMA) return no("suma_invalida");
    if (d.actual.ordenes[plaza] !== null) {
      // Ya había terminado, pero falta alguien: puede seguir cambiando sus órdenes y valen las últimas.
      const cambiado = JSON.stringify(d.actual.ordenes[plaza]) !== JSON.stringify(m.ordenes);
      if (cambiado) {
        d.actual.ordenes[plaza] = m.ordenes;
        d.actual.sumas[plaza] = m.suma;
        d.tocada = ctx.ahora;
      }
      return { plaza, respuestas: [{ para: "yo", msg: { t: "recibidas", turno: d.turno } }], cambiado };
    }
    d.actual.ordenes[plaza] = m.ordenes;
    d.actual.sumas[plaza] = m.suma;
    d.tocada = ctx.ahora;
    const respuestas = [{ para: "yo", msg: { t: "recibidas", turno: d.turno } }, { para: "otro", msg: { t: "ha_terminado", turno: d.turno, plaza } }];
    respuestas.push(...this._cerrar());
    return { plaza, respuestas, cambiado: true };
  }

  /** Cierra el turno si ya están las órdenes de todos los que siguen; devuelve lo que hay que repartir. */
  _cerrar() {
    const d = this.datos;
    const siguen = d.fichas.map((_, i) => i).filter((i) => !this.fuera.includes(i));
    if (siguen.length === 0 || siguen.some((i) => d.actual.ordenes[i] === null)) return [];
    const respuestas = [];
    const cerrado = { turno: d.turno, ordenes: d.actual.ordenes.map((o) => o ?? []), sumas: d.actual.sumas, fuera: [...this.fuera] };
    d.turnos.push(cerrado);
    respuestas.push({ para: "todos", msg: { t: "turno", turno: cerrado.turno, ordenes: cerrado.ordenes, fuera: cerrado.fuera } });
    if (new Set(siguen.map((i) => cerrado.sumas[i])).size > 1) respuestas.push({ para: "todos", msg: { t: "desincronizado", turno: cerrado.turno } });
    d.turno += 1;
    d.actual = { ordenes: vacias(this.plazas), sumas: vacias(this.plazas) };
    return respuestas;
  }

  _rendirse(plaza, ctx) {
    if (!this.creada) return { plaza, respuestas: [error("no_existe")], cambiado: false };
    if (plaza < 0) return { plaza, respuestas: [error("sin_plaza")], cambiado: false };
    if (this.datos.rendido >= 0) return { plaza, respuestas: [error("terminada")], cambiado: false };
    if (this.fuera.includes(plaza)) return { plaza, respuestas: [], cambiado: false };
    this.datos.tocada = ctx.ahora;
    const respuestas = [{ para: "todos", msg: { t: "rendido", plaza } }];
    if (this._bandos() === 2) {
      this.datos.rendido = plaza; // solo eran dos: se acabó
    } else {
      // Los demás siguen; su baja entra en la partida al cerrarse el turno, igual para todos.
      respuestas.push(...this._baja(plaza));
    }
    return { plaza, respuestas, cambiado: true };
  }

  /**
   * `empezar`: el anfitrión da la salida; las plazas libres se quitan (hacen falta al menos dos personas).
   */
  _empezar(plaza, ctx) {
    const no = (motivo) => ({ plaza, respuestas: [error(motivo)], cambiado: false });
    if (plaza !== 0) return no("sin_plaza");
    if (this.completa) return { plaza, respuestas: [], cambiado: false };
    const d = this.datos;
    const libre = d.fichas.indexOf(null);
    const n = libre < 0 ? this.plazas : libre; // se ocupan en orden: las libres van al final
    if (n < 2) return no("esperando_rival");
    for (const lista of [d.nombres, d.civs, d.colores, d.fichas, d.actual.ordenes, d.actual.sumas]) lista.length = n;
    d.espera = false;
    d.tocada = ctx.ahora;
    return { plaza, respuestas: [{ para: "todos", msg: { t: "empieza", plazas: n } }], cambiado: true };
  }

  /**
   * `equipo {sitio, equipo}`: antes de empezar, cambia el equipo (1 a 8) de un sitio de la mesa. El anfitrión, el de cualquiera; los
   * demás, solo el suyo.
   */
  _equipo(plaza, m, ctx) {
    const no = (motivo) => ({ plaza, respuestas: [error(motivo)], cambiado: false });
    if (!this.creada) return no("no_existe");
    if (plaza < 0) return no("sin_plaza");
    const sitios = this.datos.mesa?.jugadores;
    if (this.completa || !Array.isArray(sitios)) return { plaza, respuestas: [], cambiado: false };
    const { sitio, equipo } = m;
    if (!Number.isInteger(equipo) || equipo < 1 || equipo > MAX_PLAZAS) return no("mensaje_invalido");
    if (!Number.isInteger(sitio) || sitio < 0 || sitio >= sitios.length || typeof sitios[sitio] !== "object" || sitios[sitio] === null) return no("mensaje_invalido");
    // Los sitios sin máquina son de las personas, por orden de llegada.
    const suyo = sitios.map((_, i) => i).filter((i) => !sitios[i]?.ai)[plaza];
    if (plaza !== 0 && sitio !== suyo) return no("sin_plaza");
    sitios[sitio].team = equipo;
    this.datos.tocada = ctx.ahora;
    return { plaza, respuestas: [{ para: "todos", msg: { t: "mesa", mesa: this.datos.mesa } }], cambiado: true };
  }

  /**
   * `eliminado {plaza}`: esa persona ha perdido su última base y los demás siguen. Lo dice cualquiera de la sala, por si ella
   * ya no está: si no, el turno la esperaría siempre.
   */
  _eliminado(plaza, m) {
    const quien = m.plaza;
    if (!Number.isInteger(quien) || quien < 0 || quien >= this.plazas) return { plaza, respuestas: [error("mensaje_invalido")], cambiado: false };
    if (plaza < 0 || !this.completa || this.datos.rendido >= 0 || this.fuera.includes(quien)) return { plaza, respuestas: [], cambiado: false };
    return { plaza, respuestas: this._baja(quien), cambiado: true };
  }

  /** La plaza deja de contar: el turno ya no la espera. Devuelve lo que hay que repartir. */
  _baja(quien) {
    this.datos.fuera = [...this.fuera, quien];
    this.datos.actual.ordenes[quien] = null;
    this.datos.actual.sumas[quien] = null;
    return this.completa ? this._cerrar() : [];
  }

  /** Jugadores de la partida, contando los que lleva la máquina. */
  _bandos() {
    const lista = this.datos.mesa?.jugadores;
    return this.plazas + (Array.isArray(lista) ? lista.filter((j) => j?.ai).length : 0);
  }

  /** Conectados contando ya la conexión de `yo` (quien envuelve la sala puede no haberla asociado aún). */
  _conectados(ctx, yo) {
    const c = vacias(this.plazas, false).map((_, i) => !!ctx.conectados?.[i]);
    if (yo >= 0) c[yo] = true;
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
      civs: d.civs ?? vacias(this.plazas, ""),
      colores: d.colores ?? vacias(this.plazas, ""),
      mesa: d.mesa ?? null,
      espera: d.espera ?? false,
      fuera: this.fuera,
      listos: d.actual.ordenes.map((o) => o !== null),
      conectados,
      turno: d.turno,
      turnos: d.turnos.map((t) => ({ turno: t.turno, ordenes: t.ordenes, fuera: t.fuera ?? [] })),
      enviadas: d.actual.ordenes[yo] !== null,
      mias: d.actual.ordenes[yo],
      rendido: d.rendido,
      ...(d.bandos ? { bandos: true, ultima: this.ultimaDe(yo) } : {}),
    };
  }

  /** true si la sala lleva más de `CADUCIDAD_MS` sin actividad. */
  caducada(ahora) {
    return this.creada && ahora - this.datos.tocada > CADUCIDAD_MS;
  }
}
