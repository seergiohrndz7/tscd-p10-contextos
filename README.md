# P10 - Contextos de GitHub Actions

Practica de TSCD. El workflow `.github/workflows/contexts.yml` inspecciona los contextos
`github`, `env`, `vars`, `job`, `steps`, `runner`, `secrets` (solo existencia), `strategy`,
`matrix`, `needs` e `inputs`, y cambia su comportamiento segun el evento y las entradas.

- Ejecucion automatica en cada `push` a `main`.
- Ejecucion manual (`workflow_dispatch`) con entradas `environment`, `verbose` y `message`.
- Variable de repositorio opcional: `PRACTICE_LABEL`.
- Secreto ficticio opcional para la demostracion de enmascarado: `DEMO_SECRET`.
