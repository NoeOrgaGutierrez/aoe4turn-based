// Lo mete en index.html scripts/partir_web.py: sirve index.pck a partir de sus trozos.
(function () {
	const INTENTOS = 4;
	const pedir = window.fetch.bind(window);

	async function bajar(url, opciones, leer) {
		for (let intento = 1; ; intento++) {
			try {
				const respuesta = await pedir(url, opciones);
				if (!respuesta.ok) {
					throw new Error(`Failed loading file '${url}'`);
				}
				return await leer(respuesta);
			} catch (error) {
				if (intento >= INTENTOS) {
					throw error;
				}
				await new Promise((seguir) => setTimeout(seguir, 1000 * intento));
			}
		}
	}

	// Godot no avisa si la descarga se corta a medias: sin esto la barra se quedaría parada para siempre.
	function avisar() {
		const aviso = document.getElementById('status-notice');
		const barra = document.getElementById('status-progress');
		if (aviso && barra) {
			aviso.textContent = 'No se ha podido descargar el juego. Recarga la página para intentarlo otra vez.';
			aviso.style.display = 'block';
			barra.style.display = 'none';
		}
	}

	async function unir() {
		// Sin caché: una página guardada de antes pide siempre los trozos que hay publicados ahora.
		const lista = await bajar('index.pck.json', { cache: 'no-store' }, (r) => r.json());
		let siguiente = 0;
		const cuerpo = new ReadableStream({
			async pull(salida) {
				if (siguiente >= lista.trozos.length) {
					salida.close();
					return;
				}
				try {
					const datos = await bajar(lista.trozos[siguiente], undefined, (r) => r.arrayBuffer());
					siguiente += 1;
					salida.enqueue(new Uint8Array(datos));
				} catch (error) {
					avisar();
					salida.error(error);
				}
			},
		});
		return new Response(cuerpo, { headers: { 'Content-Type': 'application/octet-stream' } });
	}

	window.fetch = function (recurso, opciones) {
		return recurso === 'index.pck' ? unir() : pedir(recurso, opciones);
	};
}());
