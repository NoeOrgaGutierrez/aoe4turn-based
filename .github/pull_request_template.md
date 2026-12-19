<!-- Título: feat: / fix: / diseño: / docs: / ci: / chore:  (ver docs/GUARDRAILS.md) -->

## Resumen

<!-- Qué cambia y por qué -->

<!-- Decisiones que ha tomado el agente por su cuenta y que Noe debería revisar -->

## Issue y diseño

- Issue: closes #
- Diseño vivo: `docs/diseño/...` (o "sin cambios de reglas ni comportamiento")
<!-- Parte: K   (solo en un pedido grande: la parte de la lista `## Partes` del issue) -->
<!-- ## Partes  (solo en un PR `diseño:`: lista `- [ ] 1. ...` de partes jugables, en orden) -->

## Prueba jugando

<!-- docs/PROBAR.md: qué hizo el agente jugando (guion), qué vio en las capturas y qué no se pudo probar.
     "No aplica" si el PR no cambia el juego. -->

## Tipo de rama (GitFlow)

- [ ] feature/* → develop (pedidos: diseño y código)
- [ ] bugfix/* → develop
- [ ] ci/*, chore/*, docs/* → develop (mantenimiento)
- [ ] release/* → main + develop
- [ ] hotfix/* → main + develop

## Checklist

- [ ] El diseño vivo (`docs/diseño/`) refleja lo que cambia (reglas, números, comportamiento)
- [ ] Cada regla nueva o cambiada tiene su test y el CI pasa
- [ ] Encaja con lo que ya hay (nombres, datos en `data/`, constitución)
- [ ] Probado jugando (`docs/PROBAR.md`) y, si hace falta, en el navegador
