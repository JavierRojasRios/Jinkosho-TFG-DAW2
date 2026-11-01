# Jinkosho: Matriz de Riesgos Técnicos, Plan de Contingencia y PRL

## 1. Portada

| Dato | Valor |
|---|---|
| Equipo | Equipo Jinkosho |
| Proyecto | Jinkosho |
| Integrante | Javier Rojas Rios (Fullstack (referente Backend y Datos)) |
| Integrante | Rafael Guerrero Martin (Fullstack (referente Frontend, DevOps y Seguridad)) |
| Repositorio | [https://github.com/JavierRojasRios/Jinkosho-TFG-DAW2](https://github.com/JavierRojasRios/Jinkosho-TFG-DAW2) |
| Módulo | Proyecto Intermodular (2º DAW) |
| Fecha de entrega | 01/11/2026 |

**Contexto del proyecto.** Jinkosho es una aplicación web de seguimiento (tracker) de anime y manga (manga, manhwa y manhua). Los usuarios pueden registrar sus obras favoritas, llevar el progreso de lo que ven o leen, publicar reseñas y recibir recomendaciones. El catálogo se alimenta descargando y sincronizando la información desde MyAnimeList (MAL) para mantenerlo actualizado. Stack previsto: Node.js/Express (backend), React (frontend), PostgreSQL (base de datos), Docker Compose (entorno) y GitHub Actions (CI/CD).

## 2. Tabla de identificación y evaluación de riesgos

**Escalas utilizadas** (1 a 5). Nivel de riesgo **R = P × I**. Severidad: 🟢 Baja (R de 1 a 5), 🟡 Moderada (R de 6 a 12), 🔴 Crítica (R de 15 a 25).

| P | Probabilidad | Criterio |
|---|---|---|
| 1 | Muy baja | Menos del 10 % de que ocurra durante el proyecto |
| 2 | Baja | Entre el 10 % y el 30 % |
| 3 | Media | Entre el 30 % y el 60 % |
| 4 | Alta | Entre el 60 % y el 85 % |
| 5 | Muy alta | Más del 85 %, casi seguro |

| I | Impacto | Criterio |
|---|---|---|
| 1 | Insignificante | Sin efecto apreciable en la entrega |
| 2 | Menor | Retraso inferior a 1 día, solución sencilla |
| 3 | Moderado | Retraso de 1 a 3 días o fallo en funcionalidad secundaria |
| 4 | Mayor | Afecta a una funcionalidad principal o retraso superior a 1 semana |
| 5 | Crítico | Proyecto no entregable o datos de usuarios comprometidos |

| Código | Área | Riesgo | Descripción | P | I | R = P×I | Severidad |
|---|---|---|---|---|---|---|---|
| RT-01 | Backend / Integración | **Dependencia de la API externa de MyAnimeList** | Cambios de esquema, límites de peticiones (rate limit), caídas o bloqueo de la API de la que se importa el catálogo. | 4 | 4 | 16 | 🔴 Crítica |
| RT-02 | Base de datos | **Pérdida o corrupción de datos en el entorno de desarrollo** | Corrupción de la BD local o borrado accidental de volúmenes de Docker durante migraciones o importaciones masivas. | 3 | 4 | 12 | 🟡 Moderada |
| RT-03 | Seguridad | **Vulnerabilidades en autenticación y contenido de usuario** | Contraseñas mal protegidas, secretos expuestos, inyección SQL, XSS en reseñas o fallos de autorización entre usuarios. | 3 | 5 | 15 | 🔴 Crítica |
| RT-04 | Equipo / Control de versiones | **Conflictos de merge y regresiones en Git** | Dos desarrolladores fullstack tocando los mismos módulos generan conflictos y roturas al integrar ramas. | 4 | 3 | 12 | 🟡 Moderada |
| RT-05 | Equipo | **Indisponibilidad o sobrecarga de un integrante** | Equipo de solo 2 personas: la baja o bloqueo de una compromete plazos y deja conocimiento concentrado en una sola persona. | 3 | 5 | 15 | 🔴 Crítica |
| RT-06 | Frontend / Rendimiento | **Lentitud con catálogos grandes** | Consultas sin índices, listados sin paginación y problemas N+1 degradan la carga del catálogo y las listas de usuario. | 3 | 3 | 9 | 🟡 Moderada |
| RT-07 | Infraestructura | **Fallos de despliegue o límites del hosting / CI-CD** | Pipelines rotos, variables de entorno mal configuradas o límites de la capa gratuita del hosting que dejan la web caída. | 3 | 3 | 9 | 🟡 Moderada |
| RT-08 | Seguridad / Legal | **Incumplimiento del RGPD con datos personales** | Tratamiento de emails, listas y reseñas sin base legal, sin política de privacidad o sin posibilidad de borrar la cuenta. | 2 | 4 | 8 | 🟡 Moderada |
| RT-09 | Backend / Dependencias | **Dependencias obsoletas o incompatibles** | Una actualización de paquetes npm rompe la compilación o introduce vulnerabilidades conocidas. | 2 | 2 | 4 | 🟢 Baja |

## 3. Representación gráfica: matriz de severidad (5×5)

Filas: impacto (I). Columnas: probabilidad (P).

| Impacto ↓ / Probabilidad → | P=1 | P=2 | P=3 | P=4 | P=5 |
|---|---|---|---|---|---|
| **I=5** | 🟢 | 🟡 | 🔴 RT-03, RT-05 | 🔴 | 🔴 |
| **I=4** | 🟢 | 🟡 RT-08 | 🟡 RT-02 | 🔴 RT-01 | 🔴 |
| **I=3** | 🟢 | 🟡 | 🟡 RT-06, RT-07 | 🟡 RT-04 | 🔴 |
| **I=2** | 🟢 | 🟢 RT-09 | 🟡 | 🟡 | 🟡 |
| **I=1** | 🟢 | 🟢 | 🟢 | 🟢 | 🟢 |

Leyenda: 🟢 Baja · 🟡 Moderada · 🔴 Crítica.

## 4. Fichas del plan de contingencia

Se desarrollan los tres riesgos de mayor nivel: RT-01 (R=16), RT-03 (R=15) y RT-05 (R=15).

### Ficha de contingencia: RT-01 (Dependencia de la API externa de MyAnimeList)

- **Descripción:** Jinkosho obtiene su catálogo de MyAnimeList (a través de su API o de un intermediario como Jikan). Un cambio de esquema, el límite de peticiones, una caída prolongada o un bloqueo de acceso pueden romper la sincronización y dejar el catálogo desactualizado o vacío.
- **Probabilidad:** 4 | **Impacto:** 4 | **Nivel de riesgo (R):** 16 (🔴 Crítica)
- **Disparador (Trigger):**
  - El job de sincronización recibe HTTP 429 o 5xx en 3 reintentos consecutivos.
  - La respuesta de la API no supera la validación de esquema (campos renombrados o ausentes).
  - La última sincronización correcta tiene más de 48 horas.
- **Medidas preventivas (mitigación):**
  - Aislar la API tras un adaptador (`services/malClient`) con una interfaz propia, para poder cambiar de fuente sin tocar el resto del código.
  - La aplicación nunca consulta MAL en tiempo real para los usuarios: sirve siempre desde la BD local.
  - Cola de peticiones con espera y reintentos exponenciales (backoff) respetando el rate limit.
  - Validar cada respuesta con un esquema (Zod/Joi) antes de guardarla.
  - Importación incremental programada en horario nocturno, nunca masiva en horas de uso.
  - Mantener en el repositorio un dataset reducido (`seeds/catalog_sample.json`) para recuperar el catálogo base.
  - Tests con fixtures y mocks de la API, y revisión de los términos de uso de MAL.
- **Plan de contingencia (Plan B):**

  1. Confirmar el fallo revisando los logs del job y haciendo una petición manual con `curl` a la API.
  2. Desactivar la sincronización programada (`SYNC_ENABLED=false`) para no agravar el bloqueo por exceso de peticiones.
  3. Mantener la web operativa sirviendo el catálogo ya almacenado y mostrando la fecha de la última actualización.
  4. Si cambió el esquema: actualizar el mapper del adaptador y las fixtures, pasar los tests y desplegar un `hotfix/`.
  5. Si el bloqueo o límite persiste más de 72 h: implementar un segundo adaptador con la misma interfaz hacia una fuente alternativa (AniList o Kitsu).
  6. Si la BD quedó vacía o inconsistente: ejecutar `npm run db:seed` para restaurar el dataset base.
  7. Registrar el incidente (causa, duración, solución) en `DOCS/INCIDENTS.md`.

- **Responsable:** Javier Rojas Rios, Backend Lead / Database Admin.

### Ficha de contingencia: RT-03 (Vulnerabilidades en autenticación y contenido de usuario)

- **Descripción:** La aplicación gestiona cuentas, sesiones, reseñas y listas personales. Un fallo de seguridad (contraseñas débiles, secretos filtrados en Git, inyección SQL, XSS en reseñas o ausencia de control de propiedad sobre los recursos) comprometería los datos de los usuarios y la credibilidad del proyecto.
- **Probabilidad:** 3 | **Impacto:** 5 | **Nivel de riesgo (R):** 15 (🔴 Crítica)
- **Disparador (Trigger):**
  - Alerta de GitHub Secret scanning o Dependabot de severidad crítica.
  - Se detecta un secreto (`.env`, token, clave de BD) en el historial del repositorio.
  - Los logs muestran accesos a recursos de otro usuario o consultas anómalas.
  - Una reseña ejecuta código (script) al renderizarse.
- **Medidas preventivas (mitigación):**
  - Contraseñas con hash bcrypt o argon2; nunca en texto plano.
  - Secretos solo en variables de entorno: `.env` en `.gitignore` y `.env.example` sin valores reales.
  - Consultas parametrizadas u ORM; sanitizar y escapar el contenido de reseñas (p. ej. DOMPurify).
  - Middleware de autorización que compruebe que el recurso pertenece al usuario autenticado.
  - Limitar intentos de login (rate limiting), cabeceras de seguridad (helmet) y HTTPS.
  - Activar Dependabot, Secret scanning y `npm audit` en el pipeline de CI.
  - Revisión cruzada obligatoria de cada Pull Request antes del merge.
- **Plan de contingencia (Plan B):**

  1. Contener: revocar y rotar de inmediato el secreto comprometido (clave JWT, credenciales de BD, tokens de API) en el hosting y en GitHub Secrets.
  2. Invalidar todas las sesiones activas cambiando el secreto de firma, de modo que los usuarios deban volver a iniciar sesión.
  3. Si el secreto está en el historial: limpiarlo con `git filter-repo` o BFG, hacer force-push coordinado y que ambos integrantes vuelvan a clonar. Tratar el secreto como comprometido aunque se borre.
  4. Si hay un vector activo (XSS, SQLi): desactivar la funcionalidad afectada con un feature flag, abrir una rama `hotfix/`, corregir, añadir un test de regresión y desplegar.
  5. Analizar los logs para determinar el alcance y restaurar la BD desde el último backup si hubo manipulación de datos.
  6. Informar a los usuarios afectados y, si hubo datos personales expuestos, valorar la notificación a la AEPD en un máximo de 72 horas (art. 33 RGPD).
  7. Redactar el análisis post-mortem y actualizar la lista de comprobaciones de seguridad.

- **Responsable:** Rafael Guerrero Martin, Security Champion / DevOps.

### Ficha de contingencia: RT-05 (Indisponibilidad o sobrecarga de un integrante)

- **Descripción:** El equipo tiene solo dos personas. Una enfermedad, bloqueo, sobrecarga con otros módulos o falta de tiempo de uno de los integrantes pone en riesgo el cumplimiento de los plazos y genera dependencia de una sola persona en módulos concretos (bus factor = 1).
- **Probabilidad:** 3 | **Impacto:** 5 | **Nivel de riesgo (R):** 15 (🔴 Crítica)
- **Disparador (Trigger):**
  - Un integrante no registra actividad (commits, PR, comentarios en issues) durante 3 días laborables sin aviso justificado.
  - La velocidad real del sprint es inferior al 70 % de lo planificado.
  - Una tarea crítica lleva más de 3 días bloqueada sin responsable disponible.
- **Medidas preventivas (mitigación):**
  - Definir un MVP con prioridades MoSCoW: registro/login, catálogo, listas de seguimiento y reseñas.
  - Aplicar un límite de trabajo en curso (WIP) y reservar un 20 % de holgura en cada sprint.
  - Code review cruzada en todos los Pull Requests, para que ambos conozcan todo el código.
  - Documentar en `DOCS/` la arquitectura, los comandos de arranque y las decisiones técnicas.
  - Sincronización breve de 15 minutos al inicio de cada jornada o dos veces por semana, y seguimiento en GitHub Projects/Issues.
  - Rotar las tareas entre backend y frontend para evitar especialización excesiva.
- **Plan de contingencia (Plan B):**

  1. Contactar con la persona afectada en un máximo de 24 horas para conocer el motivo y la duración estimada.
  2. Congelar el trabajo de prioridad Could/Won't y reducir el sprint al MVP.
  3. Reasignar las issues pendientes de la persona afectada y hacer un traspaso de 30-45 minutos apoyado en la documentación y los PR abiertos.
  4. Simplificar el alcance: las recomendaciones pasan a una versión básica (por género y valoración) o se aplazan.
  5. Informar al tutor/a del proyecto si el retraso puede afectar a la fecha de entrega y acordar el alcance final.
  6. Hacer una retrospectiva breve y reajustar la capacidad prevista de los siguientes sprints.

- **Responsable:** Coordinador de sprint (rol rotativo entre Javier Rojas Rios y Rafael Guerrero Martin).

## 5. Protocolo de ergonomía y PRL del desarrollador

Este protocolo se basa en la Ley 31/1995 de Prevención de Riesgos Laborales y en el Real Decreto 488/1997 sobre trabajo con pantallas de visualización, y se aplica a los dos integrantes durante todo el ciclo de vida del proyecto.

### 5.1. Ergonomía del espacio físico de programación

**Iluminación**

- Nivel recomendado de unos 500 lux en la zona de trabajo (referencia de la guía técnica del INSST para pantallas de visualización).
- Luz natural lateral a la pantalla, nunca de frente ni a la espalda, para evitar reflejos y deslumbramientos.
- Pantalla con brillo ajustado al entorno y tema oscuro o claro según la luz ambiental; lámpara auxiliar en sesiones nocturnas.

**Postura y mobiliario**

- Borde superior de la pantalla a la altura de los ojos o ligeramente por debajo, a unos 50-70 cm de distancia.
- Espalda apoyada en el respaldo con soporte lumbar; caderas y rodillas en torno a 90 grados.
- Pies apoyados en el suelo o en un reposapiés; antebrazos apoyados y codos a unos 90 grados.
- Con portátil: usar un soporte elevador y teclado y ratón externos.

**Periféricos**

- Teclado y ratón alineados con los hombros, muñecas en posición neutra y sin flexión continuada; valorar alfombrilla o reposamuñecas.
- Usar atajos de teclado para reducir movimientos repetitivos del ratón.
- Segunda pantalla centrada o en ángulo para no mantener el cuello girado durante largos periodos.

**Entorno**

- Temperatura de 20 a 24 grados, ventilación periódica y ruido controlado (auriculares con cancelación si es necesario).
- Mantener la hidratación y no comer sobre el equipo.

### 5.2. Gestión de la carga mental y descansos

**Pausas visuales y físicas**

- Regla 20-20-20: cada 20 minutos, mirar durante 20 segundos un objeto situado a unos 6 metros.
- Técnica Pomodoro: bloques de 25 minutos de trabajo y 5 de descanso; tras 4 bloques, una pausa larga de 15 a 30 minutos.
- En cada pausa: levantarse, estirar cuello, hombros, espalda y muñecas, y caminar un poco. Las pausas no se emplean para revisar redes ni correos del trabajo.

**Organización del trabajo**

- Planificar al inicio de la jornada un máximo de 2-3 objetivos concretos, evitando el multitarea.
- Dividir las tareas en issues pequeñas y estimables; cerrar una antes de abrir otra.
- Para bugs bloqueantes: máximo 45-60 minutos en solitario antes de pedir ayuda o hacer pair programming.
- Evitar las maratones nocturnas previas a entregas: el trabajo urgente se planifica con holgura en el sprint (ver RT-05).

**Señales de alerta**

- Cefalea, ojos secos, hormigueo en manos, dolor lumbar o cervical persistente, irritabilidad o dificultad para concentrarse.
- Ante cualquiera de ellas: parar, avisar al compañero, redistribuir tareas y consultar con un profesional sanitario si persiste.

### 5.3. Compromiso de desconexión digital

**Compromiso expreso del equipo**

- Ambos integrantes reconocen el derecho a la desconexión digital (art. 88 de la LOPDGDD, Ley Orgánica 3/2018, y art. 18 de la Ley 10/2021 de trabajo a distancia).
- Franja de desconexión acordada: de 21:00 a 08:00 horas y fines de semana, durante los cuales nadie está obligado a responder mensajes, revisar Pull Requests ni hacer commits.
- En las fases de programación autónoma no se esperan respuestas inmediatas: el plazo normal de respuesta es de hasta 4 horas laborables.
- Los mensajes enviados fuera de franja se programan o se dejan para la mañana siguiente, y nunca se interpretan como una exigencia de respuesta.
- Excepción: incidente crítico en producción (por ejemplo, brecha de seguridad según RT-03). Se avisa por llamada, se acota el tiempo de intervención y se compensa con descanso equivalente al día siguiente.
- Cualquier incumplimiento reiterado se trata en la retrospectiva del sprint, sin reproches personales.

### 5.4. Revisión del protocolo

Cada integrante revisa su puesto con la lista de comprobación de 5.1 al inicio del proyecto y después de cada cambio de ubicación. El cumplimiento del protocolo se repasa en la retrospectiva de cada sprint.