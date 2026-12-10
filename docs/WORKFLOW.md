# Flujo de trabajo: SDD + GitFlow + GitHub

## Herramientas

| Herramienta | Uso |
|---|---|
| Godot 4.7 + GDScript | Motor del juego |
| Spec Kit (`specify`) | Spec-Driven Development: constitución, specs, planes y tareas |
| git-flow (AVH) | Ramas `main`, `develop`, `feature/*`, `release/*`, `hotfix/*` |
| GitHub Issues + Projects | Backlog y tablero (Spec → Plan → Tasks → En curso → Review → Hecho) |
| GitHub Actions | CI: comprobación de Godot y validación de ramas GitFlow |

## Estructura

```
.specify/          Plantillas, scripts y constitución de Spec Kit
  memory/constitution.md   Principios del proyecto (no negociables)
specs/NNN-nombre/  Una carpeta por funcionalidad
  spec.md          QUÉ y POR QUÉ (sin tecnología)
  plan.md          CÓMO (arquitectura, escenas, datos)
  tasks.md         Lista de tareas ejecutables
.github/           Plantillas de issues/PR y workflows
docs/              Documentación general
```

## Ciclo de una funcionalidad

1. **Issue**: crea un issue con la plantilla *Feature (SDD)*. Entra en la columna *Spec* del tablero.
2. **Rama**: `git flow feature start NNN-nombre` (desde `develop`).
3. **Spec**: `/speckit-specify` genera `specs/NNN-nombre/spec.md`. Opcional: `/speckit-clarify`.
4. **Plan**: `/speckit-plan` genera `plan.md` (etiqueta `sdd:plan`).
5. **Tareas**: `/speckit-tasks` genera `tasks.md` (etiqueta `sdd:tasks`). Opcional: `/speckit-analyze`.
6. **Implementación**: `/speckit-implement`, commits pequeños que referencien la tarea (`T004: ...`).
7. **PR**: `feature/NNN-nombre → develop` con la plantilla de PR; el CI debe pasar.
8. **Release**: `git flow release start 0.x.0` → PR a `main` → etiqueta de versión.

## Trabajar con Claude desde GitHub

Claude responde cuando Noe escribe `@claude` en un issue, en un comentario de PR o en una revisión
(workflow `.github/workflows/claude.yml`, reglas en `CLAUDE.md`).

1. Noe abre un issue con la plantilla *Feature (SDD)* y escribe `@claude escribe la spec`.
2. Claude crea la rama `feature/...`, escribe `spec.md` y abre un PR a `develop`.
3. Noe revisa el PR y comenta (`@claude cambia X`) o aprueba y fusiona.
4. Al fusionar, Noe cambia la etiqueta del issue a la siguiente fase (`sdd:plan`, `sdd:tasks`,
   `sdd:implement`) y comenta `@claude adelante`.
5. Se repite hasta implementar; el último PR cierra el issue con `Closes #N`.

## Etiquetas

- Tipo: `type:feature`, `type:bug`, `type:task`, `type:docs`
- Fase SDD: `sdd:spec`, `sdd:plan`, `sdd:tasks`, `sdd:implement`
- Área: `area:mapa`, `area:unidades`, `area:economia`, `area:combate`, `area:ia`, `area:ui`, `area:turnos`
- Prioridad: `prio:alta`, `prio:media`, `prio:baja`

La configuración remota (etiquetas, tablero, protección de ramas) se aplica con `scripts/setup-github.sh`.
