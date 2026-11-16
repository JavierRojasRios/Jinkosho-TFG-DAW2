# Planificación del proyecto Jinkosho (TFG DAW2)

**Contenido:** Alcance del MVP, Product Backlog estimado, Matriz RACI y Diagrama de Gantt

**Repositorio:** https://github.com/JavierRojasRios/Jinkosho-TFG-DAW2

**Fecha de elaboración:** 16 de noviembre de 2026

**Equipo:** *(completar con el nombre de cada integrante y su rol: DevOps, Backend, Frontend, QA/DBA)*

---

## 1. Definición del alcance del MVP

### 1.1 Resumen ejecutivo

**Jinkosho** es una aplicación web para aficionados al anime y al manga (manga, manhwa y manhua). Permite explorar un catálogo actualizado con datos importados de MyAnimeList (MAL), buscar y consultar fichas detalladas, y recibir recomendaciones según los géneros favoritos de cada usuario. Los usuarios registrados pueden puntuar obras, publicar y comentar reseñas, y llevar el control de su progreso. El MVP (v1.0) cubre el ciclo completo de uso: registro, descubrimiento, valoración y seguimiento. Deja fuera las funciones sociales avanzadas, las aplicaciones nativas y la inteligencia artificial.

### 1.2 Alcance de la versión 1.0

| | Funcionalidad | Descripción | HU |
|---|---|---|---|
| **In-Scope** | F1. Gestión de cuentas | Registro, inicio y cierre de sesión y configuración de géneros favoritos | HU-01, 02, 03 |
| **In-Scope** | F2. Catálogo y búsqueda | Listado de anime, manga, manhwa y manhua, búsqueda con filtros y ficha detallada | HU-04, 05, 06 |
| **In-Scope** | F3. Descubrimiento y recomendaciones | Obras populares y recomendaciones por género | HU-07, 08 |
| **In-Scope** | F4. Valoraciones y reseñas | Puntuación de obras, publicación, comentarios y gestión de reseñas propias | HU-09, 10, 11, 12 |
| **In-Scope** | F5. Importación de datos MAL | Carga y actualización de la base de datos local desde MAL | HU-13 |
| **In-Scope** | F6. Lista personal y progreso | Estado (viendo/leyendo, completado, pendiente), episodios o capítulos y favoritos | HU-14 |
| **In-Scope** | F7. Despliegue | Aplicación contenerizada y accesible en un entorno público | Tarea técnica |
| **Out-of-Scope** | X1. Aplicación móvil nativa | Solo se entrega web responsive | Versión 2.0 |
| **Out-of-Scope** | X2. Funciones sociales | Seguir usuarios, chat y mensajería privada | Versión 2.0 |
| **Out-of-Scope** | X3. Recomendaciones con IA o filtrado colaborativo | Solo se recomienda por género | Versión 2.0 |
| **Out-of-Scope** | X4. Panel de moderación y login social (OAuth) | La moderación se hará manualmente en la base de datos | Versión 2.0 |

---

## 2. Product Backlog estimado

Las HU-01 a HU-12 corresponden a los issues #1 a #12 del repositorio. Las HU-13 y HU-14 se añaden porque la importación de MAL y el seguimiento de progreso forman parte de la descripción del proyecto. Escala de estimación: 1, 2, 3, 5, 8, 13, 20 Story Points (SP).

### 2.1 Historias de usuario

#### HU-01. Registro de cuenta (3 SP)
**Como** visitante, **quiero** crear una cuenta con email, usuario y contraseña, **para** guardar mis datos y valoraciones.
- Se rechaza el registro si el email o el usuario ya existen, o si la contraseña no cumple los requisitos mínimos.
- La contraseña se almacena cifrada (hash) y nunca en texto plano.

#### HU-02. Inicio y cierre de sesión (3 SP)
**Como** usuario registrado, **quiero** iniciar y cerrar sesión, **para** acceder de forma segura a mi cuenta.
- Con credenciales válidas se accede a la aplicación; con credenciales erróneas se muestra un error sin revelar qué campo falla.
- Al cerrar sesión se invalida el token o la sesión y las rutas protegidas dejan de ser accesibles.

#### HU-03. Configuración de gustos personales (3 SP)
**Como** usuario, **quiero** elegir mis géneros favoritos, **para** recibir recomendaciones afines.
- Puedo seleccionar y modificar uno o varios géneros desde mi perfil.
- Los gustos persisten entre sesiones.

#### HU-04. Visualización de obras (5 SP)
**Como** usuario, **quiero** ver un catálogo de anime y manga (diferenciando manga, manhwa y manhua), **para** explorar obras.
- El catálogo se muestra paginado con portada, título y tipo.
- Puedo filtrar por anime o manga y por subtipo de manga.

#### HU-05. Búsqueda de anime y manga (5 SP)
**Como** usuario, **quiero** buscar obras por título y filtrar por género o tipo, **para** encontrar rápidamente lo que me interesa.
- La búsqueda devuelve resultados parciales e insensibles a mayúsculas.
- Si no hay resultados se muestra un mensaje informativo.

#### HU-06. Ficha detallada de la obra (3 SP)
**Como** usuario, **quiero** ver la ficha completa de una obra, **para** decidir si me interesa.
- La ficha muestra sinopsis, géneros, estado, episodios o capítulos, puntuación y reseñas.
- Si la obra no existe se muestra un error 404 controlado.

#### HU-07. Recomendaciones por género (8 SP)
**Como** usuario, **quiero** recibir recomendaciones según mis géneros favoritos, **para** descubrir obras nuevas.
- Las recomendaciones coinciden con al menos un género de mi perfil.
- Las obras ya incluidas en mi lista no se recomiendan.
- Si no tengo gustos configurados se me invita a definirlos.

#### HU-08. Descubrimiento de obras populares (5 SP)
**Como** usuario, **quiero** ver las obras más populares, **para** conocer lo que está en tendencia.
- Se muestra un ranking ordenado por popularidad o puntuación.
- El ranking es accesible sin iniciar sesión.

#### HU-09. Valoración de obra (3 SP)
**Como** usuario registrado, **quiero** puntuar una obra de 1 a 10, **para** expresar mi opinión.
- Solo se admiten valores enteros de 1 a 10 y una valoración por usuario y obra.
- La nota media de la obra se recalcula al valorar.

#### HU-10. Publicación de reseñas (5 SP)
**Como** usuario registrado, **quiero** escribir una reseña de una obra, **para** compartir mi opinión.
- La reseña requiere un texto mínimo y se asocia a la obra y al usuario.
- Aparece publicada en la ficha de la obra inmediatamente.

#### HU-11. Comentarios de reseñas (5 SP)
**Como** usuario registrado, **quiero** comentar reseñas de otros, **para** participar en la conversación.
- Puedo añadir comentarios a cualquier reseña, que se muestran en orden cronológico.
- No se permiten comentarios vacíos ni sin sesión iniciada.

#### HU-12. Gestión de reseñas propias (3 SP)
**Como** autor de una reseña, **quiero** editarla o eliminarla, **para** corregir o retirar mi opinión.
- Solo el autor puede editar o borrar su reseña.
- Al eliminarla desaparecen también sus comentarios asociados.

#### HU-13. Importación de datos desde MAL (13 SP)
**Como** administrador, **quiero** importar y actualizar la información de MAL en la base de datos local, **para** mantener el catálogo al día.
- El proceso carga obras con título, sinopsis, géneros, tipo e imagen sin duplicar registros ya existentes.
- Los errores de la fuente externa se registran en log sin interrumpir toda la importación.

#### HU-14. Mi lista y progreso (8 SP)
**Como** usuario, **quiero** guardar obras en mi lista con estado y progreso, y marcar favoritas, **para** llevar el control de lo que veo y leo.
- Puedo asignar un estado (viendo/leyendo, completado, pendiente) y registrar el episodio o capítulo actual.
- El progreso no puede superar el total de episodios o capítulos de la obra.

### 2.2 Carga de trabajo total

| HU | Título | SP | Bloque |
|---|---|:-:|---|
| HU-01 | Registro de cuenta | 3 | Antes de la FCT |
| HU-02 | Inicio y cierre de sesión | 3 | Antes de la FCT |
| HU-03 | Configuración de gustos personales | 3 | Antes de la FCT |
| HU-04 | Visualización de obras | 5 | Antes de la FCT |
| HU-05 | Búsqueda de anime y manga | 5 | Antes de la FCT |
| HU-06 | Ficha detallada de la obra | 3 | Antes de la FCT |
| HU-13 | Importación de datos desde MAL | 13 | Antes de la FCT |
| HU-07 | Recomendaciones por género | 8 | Durante la FCT |
| HU-08 | Descubrimiento de obras populares | 5 | Durante la FCT |
| HU-09 | Valoración de obra | 3 | Durante la FCT |
| HU-10 | Publicación de reseñas | 5 | Durante la FCT |
| HU-11 | Comentarios de reseñas | 5 | Durante la FCT |
| HU-12 | Gestión de reseñas propias | 3 | Durante la FCT |
| HU-14 | Mi lista y progreso | 8 | Durante la FCT |
| | **TOTAL** | **72** | |

**Carga total del proyecto: 72 Story Points**, de los cuales 35 SP se completan antes del inicio de la FCT (Hito 3) y 37 SP durante la FCT, con un ritmo de trabajo menor.

---

<!-- portrait -->

## 3. Matriz RACI de responsabilidades

**R** = Responsable (ejecuta), **A** = Accountable (único que responde del resultado), **C** = Consultado, **I** = Informado. **A/R** indica que el rol responde del entregable y además lo ejecuta.

| Entregable o tarea | DevOps | Backend | Frontend | QA/DBA |
|---|:-:|:-:|:-:|:-:|
| 1. Alcance del MVP y Product Backlog | C | **A/R** | R | C |
| 2. Diseño UX/UI (wireframes y prototipo) | I | C | **A/R** | C |
| 3. Modelo de datos y esquema de BD | I | C | I | **A/R** |
| 4. Arquitectura y diseño de la API REST | C | **A/R** | C | I |
| 5. Repositorio, ramas, CI/CD y entornos | **A/R** | C | C | I |
| 6. Importador MAL (HU-13) | I | **A/R** | I | R |
| 7. Backend: cuentas y gustos (HU-01 a 03) | I | **A/R** | C | C |
| 8. Backend: catálogo, búsqueda y ficha (HU-04 a 06) | I | **A/R** | C | R |
| 9. Backend: recomendaciones y populares (HU-07, 08) | I | **A/R** | I | R |
| 10. Backend: valoraciones y reseñas (HU-09 a 12) | I | **A/R** | C | C |
| 11. Backend: mi lista y progreso (HU-14) | I | **A/R** | C | C |
| 12. Frontend: cuentas y perfil (HU-01 a 03) | I | C | **A/R** | I |
| 13. Frontend: catálogo, búsqueda y ficha (HU-04 a 06) | I | C | **A/R** | I |
| 14. Frontend: recomendaciones, reseñas y mi lista (HU-07 a 12, 14) | I | C | **A/R** | I |
| 15. Integración front-back | C | R | **A/R** | C |
| 16. Pruebas unitarias, de integración y E2E | C | R | R | **A/R** |
| 17. Contenerización y despliegue | **A/R** | C | C | I |
| 18. Documentación técnica y memoria del TFG | R | R | R | **A/R** |
| 19. Demos de la FCT y presentación final | **A/R** | R | R | R |

Cada fila tiene exactamente un rol **Accountable (A)**.

---

<!-- landscape -->

## 4. Diagrama de Gantt

### 4.1 Diagrama

Diagrama escrito en Mermaid.js, que GitHub renderiza automáticamente. El documento PDF entregado incluye la misma planificación dibujada como imagen. Las dependencias entre tareas son de tipo Fin-Inicio (`after`). El calendario excluye fines de semana, el 8 de diciembre, las vacaciones de Navidad (23 dic a 7 ene), el 1 de marzo y el Jueves y Viernes Santo.

```mermaid
gantt
    title Jinkosho - Planificación TFG DAW2 (nov 2026 - may 2027)
    dateFormat YYYY-MM-DD
    axisFormat %d/%m
    tickInterval 2week
    excludes weekends, 2026-12-08, 2026-12-23, 2026-12-24, 2026-12-25, 2026-12-28, 2026-12-29, 2026-12-30, 2026-12-31, 2027-01-01, 2027-01-04, 2027-01-05, 2027-01-06, 2027-01-07, 2027-03-01, 2027-03-25, 2027-03-26

    section Diseño
    Wireframes y prototipo UX/UI                   :ux, 2026-11-16, 8d
    Modelo ER y esquema de BD                      :erd, 2026-11-16, 6d
    Diseño de API REST y arquitectura              :api, after erd, 4d
    Repositorio, CI/CD y entornos                  :ci, 2026-11-16, 7d
    Esqueleto del backend                          :back0, after api, 5d
    Esqueleto del frontend                         :front0, after ux, 5d
    Hito 2 - Diseño y arquitectura                 :crit, milestone, m2, after back0 front0 ci, 0d

    section Desarrollo Backend
    Cuentas y gustos HU-01 a 03                    :b1, after m2, 6d
    Importador MAL HU-13                           :b2, after m2, 8d
    API catálogo, búsqueda, ficha HU-04 a 06       :b3, after b2, 7d
    API recomendaciones y populares HU-07, 08      :b4, after retro, 15d
    API valoraciones y reseñas HU-09 a 12          :b5, after b4, 15d
    API mi lista y progreso HU-14                  :b6, after b5, 8d

    section Desarrollo Frontend
    UI cuentas y perfil                            :f1, after front0, 6d
    UI catálogo, búsqueda y ficha                  :f2, after f1, 8d
    UI recomendaciones y populares                 :f3, after retro, 15d
    UI valoraciones y reseñas                      :f4, after f3, 15d
    UI mi lista y progreso                         :f5, after f4, 8d

    section Integración y Pruebas
    Integración núcleo front-back                  :i1, after b1 b3 f2, 3d
    Pruebas del núcleo                             :t1, after i1, 2d
    Hito 3 - MVP núcleo integrado                  :crit, milestone, m3, after t1, 0d
    Integración recomendaciones                    :i2a, after b4 f3, 4d
    Demo FCT 1                                     :crit, milestone, d1, 2027-02-26, 0d
    Integración reseñas y mi lista                 :i2, after b6 f5, 6d
    Pruebas integración y E2E completas            :t2, after i2, 8d
    Documentación técnica y memoria                :doc, after i2a, 45d

    section FCT
    Inicio FCT / Prácticas en empresa              :crit, milestone, fct, 2027-01-22, 0d
    Replanificación y reparto horario FCT          :retro, after fct, 1d

    section Despliegue y cierre
    Contenerización y despliegue                   :dep, after t2, 5d
    Demo FCT 2                                     :crit, milestone, d2, after dep, 0d
    Corrección de errores y optimización           :fix, after d2, 10d
    Preparación de la defensa                      :prep, after fix, 15d
    Buffer y ensayo final                          :buf, after prep, 5d
    Hito 4 - Entrega final                         :crit, milestone, m4, after buf, 0d

```

### 4.2 Detalle de tareas y dependencias

| ID | Tarea | Fase | Inicio | Fin | Predecesora (Fin-Inicio) |
|---|---|---|---|---|---|
| ux | Wireframes y prototipo UX/UI | Diseño | 16 nov 2026 | 25 nov 2026 | Fecha fija |
| erd | Modelo ER y esquema de BD | Diseño | 16 nov 2026 | 23 nov 2026 | Fecha fija |
| api | Diseño de API REST y arquitectura | Diseño | 24 nov 2026 | 27 nov 2026 | erd |
| ci | Repositorio, CI/CD y entornos | Diseño | 16 nov 2026 | 24 nov 2026 | Fecha fija |
| back0 | Esqueleto del backend | Diseño | 30 nov 2026 | 4 dic 2026 | api |
| front0 | Esqueleto del frontend | Diseño | 26 nov 2026 | 2 dic 2026 | ux |
| m2 | **Hito 2 - Diseño y arquitectura** | Diseño | 4 dic 2026 | 4 dic 2026 | back0, front0, ci |
| b1 | Cuentas y gustos (HU-01 a 03) | Desarrollo Backend | 7 dic 2026 | 15 dic 2026 | m2 |
| b2 | Importador MAL (HU-13) | Desarrollo Backend | 7 dic 2026 | 17 dic 2026 | m2 |
| b3 | API catálogo, búsqueda, ficha (HU-04 a 06) | Desarrollo Backend | 18 dic 2026 | 13 ene 2027 | b2 |
| b4 | API recomendaciones y populares (HU-07, 08) | Desarrollo Backend | 25 ene 2027 | 12 feb 2027 | retro |
| b5 | API valoraciones y reseñas (HU-09 a 12) | Desarrollo Backend | 15 feb 2027 | 8 mar 2027 | b4 |
| b6 | API mi lista y progreso (HU-14) | Desarrollo Backend | 9 mar 2027 | 18 mar 2027 | b5 |
| f1 | UI cuentas y perfil | Desarrollo Frontend | 3 dic 2026 | 11 dic 2026 | front0 |
| f2 | UI catálogo, búsqueda y ficha | Desarrollo Frontend | 14 dic 2026 | 8 ene 2027 | f1 |
| f3 | UI recomendaciones y populares | Desarrollo Frontend | 25 ene 2027 | 12 feb 2027 | retro |
| f4 | UI valoraciones y reseñas | Desarrollo Frontend | 15 feb 2027 | 8 mar 2027 | f3 |
| f5 | UI mi lista y progreso | Desarrollo Frontend | 9 mar 2027 | 18 mar 2027 | f4 |
| i1 | Integración núcleo front-back | Integración y Pruebas | 14 ene 2027 | 18 ene 2027 | b1, b3, f2 |
| t1 | Pruebas del núcleo | Integración y Pruebas | 19 ene 2027 | 20 ene 2027 | i1 |
| m3 | **Hito 3 - MVP núcleo integrado** | Integración y Pruebas | 20 ene 2027 | 20 ene 2027 | t1 |
| i2a | Integración recomendaciones | Integración y Pruebas | 15 feb 2027 | 18 feb 2027 | b4, f3 |
| d1 | **Demo FCT 1** | Integración y Pruebas | 26 feb 2027 | 26 feb 2027 | Fecha fija |
| i2 | Integración reseñas y mi lista | Integración y Pruebas | 19 mar 2027 | 30 mar 2027 | b6, f5 |
| t2 | Pruebas integración y E2E completas | Integración y Pruebas | 31 mar 2027 | 9 abr 2027 | i2 |
| doc | Documentación técnica y memoria | Integración y Pruebas | 19 feb 2027 | 27 abr 2027 | i2a |
| fct | **Inicio FCT / Prácticas en empresa** | FCT | 22 ene 2027 | 22 ene 2027 | Fecha fija |
| retro | Replanificación y reparto horario FCT | FCT | 22 ene 2027 | 22 ene 2027 | fct |
| dep | Contenerización y despliegue | Despliegue y cierre | 12 abr 2027 | 16 abr 2027 | t2 |
| d2 | **Demo FCT 2** | Despliegue y cierre | 16 abr 2027 | 16 abr 2027 | dep |
| fix | Corrección de errores y optimización | Despliegue y cierre | 19 abr 2027 | 30 abr 2027 | d2 |
| prep | Preparación de la defensa | Despliegue y cierre | 3 may 2027 | 21 may 2027 | fix |
| buf | Buffer y ensayo final | Despliegue y cierre | 24 may 2027 | 28 may 2027 | prep |
| m4 | **Hito 4 - Entrega final** | Despliegue y cierre | 28 may 2027 | 28 may 2027 | buf |

<!-- portrait -->

### 4.3 Hitos de entrega

| Hito | Fecha | Contenido |
|---|---|---|
| Hito 2 | 4 dic 2026 | Diseño UX/UI, base de datos, API y esqueleto del proyecto |
| Hito 3 | 20 ene 2027 | Núcleo integrado: cuentas, catálogo, búsqueda, ficha e importador MAL (35 SP) |
| **Inicio de la FCT / Prácticas en empresa** | **22 ene 2027** | Comienza el periodo de prácticas |
| Demo funcional FCT 1 | 26 feb 2027 | Núcleo más recomendaciones y obras populares |
| Demo funcional FCT 2 | 16 abr 2027 | MVP completo desplegado (72 SP) |
| Hito 4 (entrega final) | 28 may 2027 | Entrega final y defensa del proyecto |

---

## 5. Supuestos

- Las fechas del Hito 2, Hito 3, las demos y el Hito 4 son estimaciones y deben ajustarse al calendario oficial del centro. La única fecha fija dada por el enunciado es el inicio de la FCT (22 de enero de 2027).
- Antes de la FCT el equipo trabaja a jornada completa de proyecto; durante la FCT, a un ritmo reducido, por lo que las tareas posteriores a esa fecha tienen una duración mayor para un volumen de Story Points similar.
- Los festivos excluidos son los del calendario de Andalucía considerados en el diagrama; si cambian, basta con modificar la línea `excludes` del código Mermaid.
- El stack tecnológico no condiciona esta planificación: los roles (DevOps, Backend, Frontend, QA/DBA) son los definidos por el enunciado.
