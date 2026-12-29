extends "res://tests/base_test.gd"
## Pruebas del limitador anti-saturación (#229), con tiempo simulado.


func test_un_mismo_sonido_no_pasa_de_sus_voces() -> void:
	var l := Limitador.new(24, 100)
	var ok: int = 0
	for i in 30:
		if l.pedir(&"talar", 1000 + i, i, 300, 3, 4, 0) >= 0:
			ok += 1
	assert_eq(ok, 4, "30 peticiones seguidas: solo suenan 4")
	assert_eq(l.activas(1100, &"talar"), 4, "y cuentan 4 activas")
	assert_eq(l.activas(1400), 0, "pasado su tiempo vuelven a quedar libres")
	assert_true(l.pedir(&"talar", 1400, 99, 300, 3, 4, 0) >= 0, "y se puede volver a pedir")


func test_el_intervalo_minimo_separa_los_inicios() -> void:
	var l := Limitador.new()
	assert_true(l.pedir(&"clic", 1000, 1, 100, 5, 3, 50) >= 0, "el primero pasa")
	assert_true(l.pedir(&"clic", 1030, 2, 100, 5, 3, 50) < 0, "a los 30 ms (intervalo 50) no")
	assert_true(l.pedir(&"clic", 1060, 3, 100, 5, 3, 50) >= 0, "a los 60 ms sí")


func test_tope_de_arranques_por_fotograma_salvo_avisos() -> void:
	var l := Limitador.new(24, 3)
	var ok: int = 0
	for i in 10:
		if l.pedir(StringName("s%d" % i), 1000, 7, 500, 4, 2, 0) >= 0:
			ok += 1
	assert_eq(ok, 3, "solo 3 sonidos nuevos en un mismo fotograma")
	assert_true(l.pedir(&"alarma", 1000, 7, 500, Limitador.PRIO_AVISO, 1, 0) >= 0, "un aviso entra aunque el fotograma esté lleno")
	assert_true(l.pedir(&"otro", 1016, 8, 500, 4, 2, 0) >= 0, "en el fotograma siguiente vuelve a haber sitio")


func test_con_todo_ocupado_manda_la_prioridad() -> void:
	var l := Limitador.new(2, 100)
	assert_true(l.pedir(&"a", 1000, 1, 5000, 3, 5, 0) >= 0, "a")
	assert_true(l.pedir(&"b", 1001, 2, 5000, 5, 5, 0) >= 0, "b")
	assert_true(l.pedir(&"c", 1002, 3, 5000, 3, 5, 0) < 0, "c, de igual prioridad que a, no desplaza a nadie")
	var ranura: int = l.pedir(&"d", 1003, 4, 5000, 8, 5, 0)
	assert_true(ranura >= 0, "d, de más prioridad, entra")
	assert_eq(l.activas(1004, &"a"), 0, "y desplaza al de menos prioridad (a)")
	assert_eq(l.activas(1004, &"b"), 1, "b sigue")
