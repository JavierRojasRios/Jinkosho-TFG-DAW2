# Especificación de Requisitos Software (ERS): Jinkosho

| Dato | Valor |
|---|---|
| Proyecto | Jinkosho: tracker y recomendador de anime y manga |
| Equipo | Javier Rojas Ríos (Backend y QA/DBA) y Rafael Guerrero Martín (Frontend y DevOps) |
| Repositorio | [https://github.com/JavierRojasRios/Jinkosho-TFG-DAW2](https://github.com/JavierRojasRios/Jinkosho-TFG-DAW2) |
| Módulo | Proyecto Intermodular (2.º DAW) |
| Versión del documento | 1.0 (Hito 2) |
| Fecha | 22/11/2026 |
| Estándar de referencia | IEEE 830 / ISO/IEC/IEEE 29148 |

---

## 1. Introducción

### 1.1 Propósito

Este documento especifica los requisitos funcionales y no funcionales de la versión 1.0 (MVP) de **Jinkosho**. Su finalidad es servir de acuerdo técnico entre el equipo y el tutor del proyecto. Define **qué** debe hacer el sistema, pero no **cómo** se programa: el diseño de la arquitectura y de la base de datos se aborda en la Sesión 8 tomando esta ERS como punto de partida.

Destinatarios: el tutor del proyecto (validación), los dos integrantes del equipo (desarrollo y pruebas) y cualquier evaluador del TFG.

### 1.2 Alcance del sistema

Jinkosho es una aplicación web para aficionados al anime y al manga (manga, manhwa y manhua). Permite:

- Explorar un catálogo actualizado con datos importados de MyAnimeList (MAL), buscar obras y consultar su ficha.
- Registrarse, configurar géneros favoritos y recibir recomendaciones basadas en ellos.
- Llevar una lista personal con el estado y el progreso (episodio o capítulo) de cada obra.
- Puntuar obras, publicar reseñas y comentar las reseñas de otros usuarios.

**Fuera del alcance de la v1.0** (definido en la Sesión 6): aplicación móvil nativa, funciones sociales (seguir usuarios, chat), recomendaciones con IA o filtrado colaborativo, panel de moderación y login social (OAuth).

### 1.3 Definiciones y acrónimos

| Término | Significado |
|---|---|
| MAL | MyAnimeList, base de datos pública de anime y manga de la que se importa el catálogo |
| Obra | Cualquier anime, manga, manhwa o manhua del catálogo |
| HU | Historia de Usuario del Product Backlog (Sesión 6) |
| RF / RNF | Requisito Funcional / Requisito No Funcional |
| MVP | Producto Mínimo Viable (versión 1.0) |
| Sesión | Registro guardado en el servidor (en PostgreSQL) que identifica al usuario conectado; el navegador solo guarda su identificador en una cookie |
| SPA | Single Page Application, aplicación web de una sola página |
| MoSCoW | Método de priorización: Must, Should, Could, Won't |
| p95 | Percentil 95: el 95 % de las mediciones están por debajo del valor indicado |

### 1.4 Perspectiva del producto

Jinkosho es un sistema nuevo e independiente con arquitectura desacoplada:

- **Frontend:** SPA en React que se ejecuta en el navegador del usuario.
- **Backend:** API REST en Node.js con Express que intercambia JSON y autentica mediante sesiones guardadas en el servidor (cookie de sesión).
- **Persistencia:** base de datos PostgreSQL con el catálogo local y los datos de los usuarios.
- **Fuente externa:** API de MyAnimeList. Solo la consulta el proceso de importación; los usuarios siempre leen el catálogo desde la base de datos local.
- **Infraestructura:** todos los servicios se ejecutan en contenedores Docker orquestados con Docker Compose.

### 1.5 Roles de usuario

| Rol | Descripción | Permisos principales |
|---|---|---|
| **Invitado** | Visitante sin sesión iniciada | Ver catálogo, buscar, consultar fichas, reseñas y ranking de populares. Registrarse e iniciar sesión |
| **Usuario registrado** | Persona con cuenta y sesión activa | Todo lo del invitado, más: configurar géneros favoritos, recibir recomendaciones, gestionar su lista y progreso, puntuar, publicar, editar y borrar sus reseñas y comentar reseñas. Darse de baja y descargar sus datos |
| **Administrador** | Integrante del equipo con rol `admin` en la base de datos | Lanzar y supervisar la importación de datos desde MAL y consultar su registro de ejecuciones |

### 1.6 Restricciones generales

- **Tecnológicas:** React (frontend), Node.js con Express (backend), PostgreSQL (base de datos), Docker Compose (entorno) y GitHub Actions (integración continua), según el stack de la Sesión 4.
- **Fuente de datos:** el uso de la API de MAL exige registrar la aplicación y obtener un *client ID*, y está sujeto a sus límites de peticiones y condiciones de uso. El proyecto es académico y sin ánimo de lucro.
- **Legales:** RGPD, LOPDGDD y LSSI-CE (ver Hito 1). La aplicación se ejecuta en local con Docker, en los equipos del equipo de desarrollo (España, UE); no se usan proveedores cloud.
- **Económicas:** presupuesto de 0 €; solo se usan herramientas gratuitas y el despliegue es local (Hito 1).
- **De equipo y calendario:** dos desarrolladores; entrega final en mayo de 2027, con la FCT empezando el 22/01/2027.
- **Entorno de uso:** últimas dos versiones de Chrome, Firefox, Edge y Safari, en escritorio y móvil. Interfaz en español.

---

## 2. Requisitos funcionales

Cada requisito indica su prioridad MoSCoW, la HU de la que procede, las entradas, las reglas de negocio y las salidas. Los endpoints son orientativos y se confirmarán en el diseño de la API (Sesión 8).

### 2.1 Módulo de usuarios y perfiles

#### RF-01. Registro de cuenta

| Campo | Detalle |
|---|---|
| Prioridad | **Must** |
| HU asociada | HU-01 |
| Actor | Invitado |
| Descripción | El sistema debe permitir crear una cuenta nueva con email, nombre de usuario y contraseña. |
| Entradas | `email`, `username`, `password`, `acepta_privacidad` (booleano), `mayor_14` (booleano) |
| Reglas de negocio | 1. `email` con formato válido y único (sin distinguir mayúsculas). 2. `username` de 3 a 20 caracteres (letras, números y guion bajo) y único. 3. `password` de al menos 8 caracteres con al menos una letra y un número. 4. `acepta_privacidad` y `mayor_14` deben ser `true` (casillas desmarcadas por defecto). 5. La contraseña se guarda solo como hash bcrypt. 6. Si el email o el usuario ya existen se devuelve `409 Conflict` indicando el campo; si algún dato no es válido, `400 Bad Request` con la lista de errores. |
| Salidas | `201 Created` con los datos públicos del usuario (sin contraseña) y redirección a la configuración de géneros favoritos. |

#### RF-02. Inicio de sesión

| Campo | Detalle |
|---|---|
| Prioridad | **Must** |
| HU asociada | HU-02 |
| Actor | Invitado |
| Descripción | El sistema debe autenticar al usuario con email (o nombre de usuario) y contraseña y abrir una sesión. |
| Entradas | `identificador` (email o username), `password` |
| Reglas de negocio | 1. Si las credenciales son correctas se crea una sesión en el servidor (guardada en PostgreSQL) que caduca tras 60 minutos sin actividad, y el navegador recibe solo su identificador en una cookie `HttpOnly`, `SameSite=Lax` y `Secure` cuando se sirve por HTTPS. El identificador de sesión se regenera en cada inicio de sesión. 2. Si son incorrectas se devuelve `401 Unauthorized` con un mensaje genérico ("Credenciales incorrectas") que no revela qué campo falla. 3. Tras 5 intentos fallidos en 15 minutos desde la misma IP para la misma cuenta se devuelve `429 Too Many Requests` hasta que pase ese tiempo. |
| Salidas | `200 OK` con los datos públicos del usuario y su rol; la interfaz muestra el menú de usuario. |

#### RF-03. Cierre de sesión

| Campo | Detalle |
|---|---|
| Prioridad | **Must** |
| HU asociada | HU-02 |
| Actor | Usuario registrado |
| Descripción | El sistema debe permitir cerrar la sesión activa. |
| Entradas | Cookie de sesión |
| Reglas de negocio | 1. Se elimina la sesión de la base de datos y se borra la cookie. 2. Cualquier petición posterior con esa cookie a una ruta protegida devuelve `401 Unauthorized`. |
| Salidas | `204 No Content` y redirección a la página de inicio. |

#### RF-04. Configuración de géneros favoritos

| Campo | Detalle |
|---|---|
| Prioridad | **Should** |
| HU asociada | HU-03 |
| Actor | Usuario registrado |
| Descripción | El sistema debe permitir seleccionar y modificar los géneros favoritos del usuario desde su perfil. |
| Entradas | Lista de identificadores de género (`generos[]`) |
| Reglas de negocio | 1. Se admiten de 1 a 10 géneros, que deben existir en el catálogo. 2. Cada nueva selección sustituye por completo a la anterior. 3. Los géneros se guardan en la base de datos y se mantienen entre sesiones. |
| Salidas | `200 OK` con la lista de géneros guardada; mensaje de confirmación en la interfaz. |

### 2.2 Módulo de catálogo y descubrimiento

#### RF-05. Listado del catálogo

| Campo | Detalle |
|---|---|
| Prioridad | **Must** |
| HU asociada | HU-04 |
| Actor | Invitado y usuario registrado |
| Descripción | El sistema debe mostrar el catálogo de obras paginado, diferenciando anime, manga, manhwa y manhua. |
| Entradas | `tipo` (opcional: anime, manga, manhwa, manhua), `pagina` (por defecto 1), `tamano` (por defecto 24, máximo 60), `orden` (título, puntuación, año) |
| Reglas de negocio | 1. Cada tarjeta muestra portada, título, tipo y puntuación media. 2. Un valor de `tamano` superior a 60 se limita a 60. 3. Un `tipo` no reconocido devuelve `400 Bad Request`. |
| Salidas | `200 OK` con la lista de obras y los metadatos de paginación (`total`, `pagina`, `paginas`). |

#### RF-06. Búsqueda y filtrado de obras

| Campo | Detalle |
|---|---|
| Prioridad | **Must** |
| HU asociada | HU-05 |
| Actor | Invitado y usuario registrado |
| Descripción | El sistema debe buscar obras por título y permitir filtrar por género, tipo, estado de emisión o publicación y año. |
| Entradas | `q` (texto), `generos[]`, `tipo`, `estado` (en emisión, finalizado, próximamente), `anio` |
| Reglas de negocio | 1. `q` debe tener al menos 2 caracteres. 2. La búsqueda es parcial y no distingue mayúsculas ni tildes ("shingeki" encuentra "Shingeki no Kyojin"). 3. Busca en el título original y en los títulos alternativos (inglés y japonés). 4. Los filtros se combinan con lógica Y. 5. Los resultados se paginan igual que en RF-05. |
| Salidas | `200 OK` con los resultados paginados; si no hay coincidencias, lista vacía y el mensaje "No se han encontrado obras con esos criterios". |

#### RF-07. Ficha detallada de una obra

| Campo | Detalle |
|---|---|
| Prioridad | **Must** |
| HU asociada | HU-06 |
| Actor | Invitado y usuario registrado |
| Descripción | El sistema debe mostrar toda la información de una obra. |
| Entradas | `id` de la obra |
| Reglas de negocio | 1. La ficha incluye título, títulos alternativos, portada, sinopsis, géneros, tipo, estado, número de episodios o capítulos, año, puntuación de MAL, puntuación media de Jinkosho y número de valoraciones. 2. Las reseñas se muestran paginadas de 10 en 10, de la más reciente a la más antigua. 3. Si el usuario tiene sesión se muestran también su estado, progreso, puntuación y si es favorita. 4. Si el `id` no existe se devuelve `404 Not Found` y la interfaz muestra una página de error propia. |
| Salidas | `200 OK` con los datos de la obra. |

#### RF-08. Importación y sincronización desde MyAnimeList

| Campo | Detalle |
|---|---|
| Prioridad | **Must** |
| HU asociada | HU-13 |
| Actor | Administrador y proceso programado |
| Descripción | El sistema debe importar y actualizar en la base de datos local las obras de MAL para mantener el catálogo al día. |
| Entradas | Lanzamiento manual del administrador o tarea programada diaria a las 03:00; `tipo` de obra a sincronizar (opcional) |
| Reglas de negocio | 1. Cada obra se identifica por su `mal_id`: si ya existe se actualiza y si no, se inserta (sin duplicados). 2. Se importan título, títulos alternativos, sinopsis, géneros, tipo, estado, episodios o capítulos, año, puntuación, popularidad e imagen. 3. Cada respuesta se valida contra un esquema antes de guardarse; los registros no válidos se descartan y se anotan en el log. 4. Se respeta el límite de peticiones (como máximo 1 por segundo, configurable) y ante errores `429` o `5xx` se reintenta 3 veces con espera creciente. 5. El error de una obra no detiene la importación del resto. 6. Cada ejecución guarda inicio, fin, obras insertadas, actualizadas y fallidas. 7. Solo puede haber una importación en curso; un segundo lanzamiento devuelve `409 Conflict`. |
| Salidas | `202 Accepted` al lanzarla; resumen de la ejecución consultable por el administrador. |

### 2.3 Módulo de recomendaciones

#### RF-09. Recomendaciones por género

| Campo | Detalle |
|---|---|
| Prioridad | **Should** |
| HU asociada | HU-07 |
| Actor | Usuario registrado |
| Descripción | El sistema debe recomendar obras según los géneros favoritos del usuario. |
| Entradas | Sesión del usuario; `tipo` (opcional) |
| Reglas de negocio | 1. Cada obra recomendada comparte al menos un género con los favoritos del usuario. 2. Se excluyen las obras que ya están en la lista personal del usuario. 3. El orden es: mayor número de géneros en común y, en caso de empate, mayor puntuación. 4. Se devuelven como máximo 20 obras. 5. Si el usuario no tiene géneros configurados se devuelve una lista vacía con el indicador `requiereGeneros = true`, y la interfaz le invita a configurarlos (RF-04). |
| Salidas | `200 OK` con la lista de obras recomendadas y los géneros que motivan cada recomendación. |

#### RF-10. Ranking de obras populares

| Campo | Detalle |
|---|---|
| Prioridad | **Should** |
| HU asociada | HU-08 |
| Actor | Invitado y usuario registrado |
| Descripción | El sistema debe mostrar un ranking de las obras más populares, accesible sin iniciar sesión. |
| Entradas | `tipo` (opcional), `criterio` (popularidad o puntuación) |
| Reglas de negocio | 1. Por popularidad se ordena según el número de miembros en MAL; por puntuación, según la nota media. 2. Se muestran las 50 primeras obras. 3. El ranking se recalcula como mucho una vez por hora (resultado en caché). |
| Salidas | `200 OK` con la lista ordenada y la posición de cada obra. |

### 2.4 Módulo de comunidad y opiniones

#### RF-11. Valoración de obras

| Campo | Detalle |
|---|---|
| Prioridad | **Should** |
| HU asociada | HU-09 |
| Actor | Usuario registrado |
| Descripción | El sistema debe permitir puntuar una obra de 1 a 10, modificar la puntuación o retirarla. |
| Entradas | `id` de la obra, `puntuacion` |
| Reglas de negocio | 1. Solo se admiten enteros de 1 a 10; otro valor devuelve `400 Bad Request`. 2. Hay una única valoración por usuario y obra: una nueva puntuación sustituye a la anterior. 3. Al crear, cambiar o borrar una valoración se recalcula la media de la obra y el número de valoraciones. |
| Salidas | `200 OK` con la puntuación del usuario y la nueva media de la obra. |

#### RF-12. Publicación de reseñas

| Campo | Detalle |
|---|---|
| Prioridad | **Should** |
| HU asociada | HU-10 |
| Actor | Usuario registrado |
| Descripción | El sistema debe permitir escribir una reseña de una obra. |
| Entradas | `id` de la obra, `texto`, `contiene_spoilers` (booleano) |
| Reglas de negocio | 1. `texto` de 50 a 5.000 caracteres. 2. Una sola reseña por usuario y obra; si ya existe se devuelve `409 Conflict` y se propone editarla (RF-14). 3. El texto se limpia de HTML y scripts antes de guardarse y se escapa al mostrarse. 4. Si `contiene_spoilers` es verdadero, la reseña se muestra oculta hasta que el lector pulse "Mostrar". |
| Salidas | `201 Created`; la reseña aparece inmediatamente en la ficha de la obra con su autor y fecha. |

#### RF-13. Comentarios en reseñas

| Campo | Detalle |
|---|---|
| Prioridad | **Could** |
| HU asociada | HU-11 |
| Actor | Usuario registrado (para comentar) e invitado (para leer) |
| Descripción | El sistema debe permitir comentar reseñas de otros usuarios. |
| Entradas | `id` de la reseña, `texto` |
| Reglas de negocio | 1. `texto` de 1 a 1.000 caracteres, sin contar espacios al principio y al final; un comentario vacío devuelve `400 Bad Request`. 2. Para comentar hace falta sesión; sin ella se devuelve `401 Unauthorized`. 3. Los comentarios se muestran en orden cronológico ascendente, paginados de 20 en 20. 4. El contenido se limpia igual que en RF-12. |
| Salidas | `201 Created` con el comentario publicado. |

#### RF-14. Edición y eliminación de reseñas propias

| Campo | Detalle |
|---|---|
| Prioridad | **Should** |
| HU asociada | HU-12 |
| Actor | Usuario registrado (autor de la reseña) |
| Descripción | El sistema debe permitir al autor editar o eliminar sus propias reseñas. |
| Entradas | `id` de la reseña; para editar, `texto` y `contiene_spoilers` |
| Reglas de negocio | 1. Solo el autor puede editar o borrar la reseña; otro usuario recibe `403 Forbidden`. 2. La edición aplica las mismas validaciones que RF-12 y guarda la fecha de modificación, que se muestra como "editada". 3. Al eliminar una reseña se eliminan también sus comentarios. 4. La interfaz pide confirmación antes de eliminar. |
| Salidas | Edición: `200 OK` con la reseña actualizada. Eliminación: `204 No Content`. |

### 2.5 Módulo de seguimiento personal

#### RF-15. Lista personal y progreso

| Campo | Detalle |
|---|---|
| Prioridad | **Must** |
| HU asociada | HU-14 |
| Actor | Usuario registrado |
| Descripción | El sistema debe permitir añadir obras a la lista personal con un estado y un progreso, y consultarla filtrada por estado. |
| Entradas | `id` de la obra, `estado` (viendo/leyendo, pendiente, completado), `progreso` (episodio o capítulo actual) |
| Reglas de negocio | 1. Cada obra aparece una sola vez en la lista de un usuario. 2. `progreso` es un entero mayor o igual que 0 y no puede superar el total de episodios o capítulos de la obra; si la obra sigue en emisión y el total es desconocido, no hay límite superior. 3. Al marcar una obra como completada, el progreso pasa a ser el total. Al alcanzar el total, el estado cambia automáticamente a completado. 4. La lista se puede filtrar por estado y por tipo de obra, y muestra el porcentaje de avance. 5. El usuario puede quitar una obra de su lista. |
| Salidas | `200 OK` con la entrada actualizada; la lista se refleja en el perfil del usuario. |

#### RF-16. Obras favoritas

| Campo | Detalle |
|---|---|
| Prioridad | **Could** |
| HU asociada | HU-14 |
| Actor | Usuario registrado |
| Descripción | El sistema debe permitir marcar y desmarcar obras como favoritas. |
| Entradas | `id` de la obra |
| Reglas de negocio | 1. Marcar una obra que ya es favorita no crea duplicados (la operación es idempotente). 2. Las favoritas se muestran en una sección del perfil, ordenadas por fecha en que se marcaron. |
| Salidas | `200 OK` con el estado de favorito actualizado. |

---

## 3. Requisitos no funcionales

Todos los RNF incluyen una métrica objetiva y la forma de comprobarla.

| Código | Categoría | Requisito | Métrica de verificación |
|---|---|---|---|
| RNF-01 | Rendimiento (API) | Los endpoints de catálogo y búsqueda deben responder con rapidez con un catálogo de tamaño real. | p95 < 300 ms en `GET /api/obras` (listado y búsqueda) con 20.000 obras en la base de datos y 50 usuarios concurrentes (prueba de carga con k6 o autocannon). |
| RNF-02 | Rendimiento (cliente) | Las páginas principales deben cargar rápido también en móvil. | Lighthouse (modo móvil) en la página del catálogo: Performance ≥ 80 y LCP < 2,5 s. Paquete JavaScript inicial ≤ 250 KB comprimido (gzip). |
| RNF-03 | Seguridad (autenticación y autorización) | Las credenciales y las sesiones deben estar protegidas y cada usuario solo puede modificar sus propios recursos. | Contraseñas con bcrypt de coste ≥ 12. Sesiones en el servidor (`express-session` guardadas en PostgreSQL) que caducan tras ≤ 60 min sin actividad, con cookie `HttpOnly`, `SameSite=Lax` y `Secure` en HTTPS, y regeneración del identificador al iniciar sesión. Los tests de integración comprueban que una petición sin sesión a una ruta privada devuelve `401` y que modificar un recurso ajeno devuelve `403`. |
| RNF-04 | Seguridad (aplicación) | La aplicación debe protegerse frente a las vulnerabilidades web más comunes (OWASP Top 10). | Todas las consultas SQL son parametrizadas con el driver `pg` (0 consultas SQL concatenadas en la revisión de código). Cabeceras de seguridad con helmet. Contenido de usuario saneado (prueba: una reseña con `<script>` no se ejecuta). `npm audit` sin vulnerabilidades altas ni críticas en el pipeline de CI. 0 secretos en el repositorio (GitHub Secret scanning activado). |
| RNF-05 | Cumplimiento RGPD | El tratamiento de datos personales debe cumplir el RGPD y la LOPDGDD. | Casilla de consentimiento desmarcada por defecto y enlazada a la política de privacidad. `DELETE /api/users/me` borra la cuenta y sus datos personales en el momento (reseñas, comentarios, valoraciones y lista incluidos). `GET /api/users/me/export` devuelve los datos del usuario en JSON (portabilidad). La base de datos se ejecuta en local (contenedor Docker en la UE) y sus datos no se ceden a terceros. Los logs con IP se conservan como máximo 30 días. |
| RNF-06 | Usabilidad y accesibilidad | La interfaz debe ser accesible y adaptarse a cualquier tamaño de pantalla. | Cumplimiento de WCAG 2.1 nivel AA: Lighthouse Accessibility ≥ 90 y 0 errores críticos con axe DevTools en catálogo, ficha, login y lista. Contraste de texto ≥ 4,5:1. Todas las acciones se pueden hacer solo con teclado. Diseño sin scroll horizontal entre 360 px y 1920 px de ancho. |
| RNF-07 | Despliegue e infraestructura (Docker) | El entorno completo debe levantarse de forma automática y reproducible en cualquier equipo. | `docker compose up -d --build` levanta frontend, backend y base de datos en menos de 5 minutos en un equipo limpio con Docker instalado. `GET /api/health` devuelve `200` con el estado de la base de datos. Imágenes basadas en imágenes oficiales `alpine`, compatibles con Linux x86_64 y ARM64. |
| RNF-08 | Mantenibilidad y calidad | El código debe estar probado y revisado antes de integrarse en la rama principal. | Cobertura de líneas ≥ 70 % en el backend, medida con Vitest (la misma herramienta de tests se usa en backend y frontend). GitHub Actions ejecuta lint y tests en cada Pull Request, y no se puede hacer merge si fallan. ESLint con 0 errores. Cada Pull Request lleva la aprobación del otro integrante. |
| RNF-09 | Disponibilidad y fiabilidad | La aplicación debe seguir funcionando aunque MAL no esté disponible, y los datos deben poder recuperarse. | 0 llamadas a MAL durante las peticiones de los usuarios (el catálogo se sirve siempre desde la base de datos local). Volcado con `pg_dump` antes de cada demo y de cada cambio de esquema. Restauración completa desde el volcado en menos de 30 minutos (ensayo documentado). |
| RNF-10 | Compatibilidad | La aplicación debe funcionar en los navegadores más usados. | Las pruebas E2E de Playwright pasan en Chromium, Firefox y WebKit. Soporte para las dos últimas versiones de Chrome, Firefox, Edge y Safari. |

---

## 4. Priorización y matriz de trazabilidad

### 4.1 Resumen MoSCoW

| Prioridad | Requisitos funcionales | Significado en Jinkosho |
|---|---|---|
| **Must** | RF-01, RF-02, RF-03, RF-05, RF-06, RF-07, RF-08, RF-15 | Núcleo del MVP: cuentas, catálogo con datos de MAL y lista personal. Sin ellos la aplicación no es útil. |
| **Should** | RF-04, RF-09, RF-10, RF-11, RF-12, RF-14 | Recomendaciones, valoraciones y reseñas. Aportan el valor diferencial y están planificadas en la v1.0, pero el MVP funcionaría sin ellas. |
| **Could** | RF-13, RF-16 | Comentarios en reseñas y favoritos. Se recortan primero si hay retrasos (plan de contingencia RT-05). |
| **Won't (v1.0)** | Sin RF | Aplicación móvil nativa, funciones sociales, recomendaciones con IA y login social/moderación (Out-of-Scope de la Sesión 6). |

Todos los RNF se consideran **Must**, porque condicionan la arquitectura y los criterios de evaluación (seguridad, RGPD, accesibilidad y Docker).

### 4.2 Matriz de trazabilidad RF ↔ HU ↔ pruebas

| ID requisito | Nombre del requisito | Prioridad | HU (Sesión 6) | Módulo técnico | Caso de prueba |
|---|---|---|---|---|---|
| RF-01 | Registro de cuenta | Must | HU-01 | Auth / Backend + Frontend | TC-AUTH-01 |
| RF-02 | Inicio de sesión | Must | HU-02 | Auth / Backend + Frontend | TC-AUTH-02 |
| RF-03 | Cierre de sesión | Must | HU-02 | Auth / Backend | TC-AUTH-03 |
| RF-04 | Configuración de géneros favoritos | Should | HU-03 | Usuarios / Backend + Frontend | TC-USR-01 |
| RF-05 | Listado del catálogo | Must | HU-04 | Catálogo / API + Frontend | TC-CAT-01 |
| RF-06 | Búsqueda y filtrado | Must | HU-05 | Catálogo / API + BD | TC-CAT-02 |
| RF-07 | Ficha detallada | Must | HU-06 | Catálogo / API + Frontend | TC-CAT-03 |
| RF-08 | Importación desde MAL | Must | HU-13 | Importador / Backend + BD | TC-IMP-01 |
| RF-09 | Recomendaciones por género | Should | HU-07 | Recomendaciones / Backend | TC-REC-01 |
| RF-10 | Ranking de populares | Should | HU-08 | Recomendaciones / API | TC-REC-02 |
| RF-11 | Valoración de obras | Should | HU-09 | Comunidad / Backend + BD | TC-COM-01 |
| RF-12 | Publicación de reseñas | Should | HU-10 | Comunidad / Backend + Frontend | TC-COM-02 |
| RF-13 | Comentarios en reseñas | Could | HU-11 | Comunidad / Backend + Frontend | TC-COM-03 |
| RF-14 | Gestión de reseñas propias | Should | HU-12 | Comunidad / Backend | TC-COM-04 |
| RF-15 | Lista personal y progreso | Must | HU-14 | Seguimiento / Backend + Frontend | TC-LST-01 |
| RF-16 | Obras favoritas | Could | HU-14 | Seguimiento / Backend + Frontend | TC-LST-02 |

### 4.3 Comprobación inversa HU → RF

| HU | Título (Sesión 6) | SP | Requisitos que la cubren |
|---|---|:-:|---|
| HU-01 | Registro de cuenta | 3 | RF-01 |
| HU-02 | Inicio y cierre de sesión | 3 | RF-02, RF-03 |
| HU-03 | Configuración de gustos personales | 3 | RF-04 |
| HU-04 | Visualización de obras | 5 | RF-05 |
| HU-05 | Búsqueda de anime y manga | 5 | RF-06 |
| HU-06 | Ficha detallada de la obra | 3 | RF-07 |
| HU-07 | Recomendaciones por género | 8 | RF-09 |
| HU-08 | Descubrimiento de obras populares | 5 | RF-10 |
| HU-09 | Valoración de obra | 3 | RF-11 |
| HU-10 | Publicación de reseñas | 5 | RF-12 |
| HU-11 | Comentarios de reseñas | 5 | RF-13 |
| HU-12 | Gestión de reseñas propias | 3 | RF-14 |
| HU-13 | Importación de datos desde MAL | 13 | RF-08 |
| HU-14 | Mi lista y progreso | 8 | RF-15, RF-16 |

**Resultado:** las 14 HU del Product Backlog (72 SP) están cubiertas por al menos un RF, y los 16 RF proceden de una HU. No hay requisitos huérfanos ni historias sin respaldo funcional.

### 4.4 Trazabilidad de los requisitos no funcionales

| RNF | Requisitos e historias a los que afecta | Caso de prueba |
|---|---|---|
| RNF-01 Rendimiento (API) | RF-05, RF-06, RF-09, RF-10 (HU-04, 05, 07, 08) | TC-PERF-01 |
| RNF-02 Rendimiento (cliente) | RF-05, RF-07 (HU-04, 06) | TC-PERF-02 |
| RNF-03 Seguridad (autenticación) | RF-01, RF-02, RF-03, RF-14 (HU-01, 02, 12) | TC-SEC-01 |
| RNF-04 Seguridad (aplicación) | RF-06, RF-12, RF-13 (HU-05, 10, 11) | TC-SEC-02 |
| RNF-05 RGPD | RF-01 y datos de todos los módulos (HU-01, 09 a 12, 14) | TC-RGPD-01 |
| RNF-06 Accesibilidad | Todas las pantallas (HU-01 a HU-14) | TC-UX-01 |
| RNF-07 Docker | Todo el sistema | TC-OPS-01 |
| RNF-08 Calidad | Todo el sistema (Definition of Done) | Pipeline de CI |
| RNF-09 Fiabilidad | RF-08 (HU-13) | TC-IMP-02 |
| RNF-10 Compatibilidad | Todas las pantallas | TC-E2E-01 |
