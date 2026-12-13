# Jinkosho · Diseño y creación de la base de datos

**Proyecto Intermodular · 2.º DAW — Tarea práctica Sesión 9**
**Equipo:** Javier Rojas Ríos (Backend y QA/DBA) · Rafael Guerrero Martín (Frontend y DevOps)
**SGBD:** PostgreSQL 17 (el script también se ha ejecutado en PostgreSQL 16)
**Archivos:** [`DOCS/DB_DESIGN.md`](./DB_DESIGN.md) · [`DB/init.sql`](../DB/init.sql) · [`DB/tests_integridad.sql`](../DB/tests_integridad.sql)

---

## 1. Introducción

Jinkosho es un tracker y recomendador de anime y manga (manga, manhwa y manhua). El modelo de datos soporta los 16 requisitos funcionales de la ERS (`DOCS/ERS.md`) y los 10 no funcionales que afectan a la base de datos (rendimiento, seguridad, RGPD y fiabilidad).

El dominio se organiza en cinco bloques:

| Bloque | Entidades | Requisitos |
|---|---|---|
| Usuarios y perfiles | `usuarios`, `generos`, `usuario_generos`, `tokens_revocados` | RF-01 a RF-04 |
| Catálogo (herencia) | `obras` → `animes`, `mangas`; `obra_generos` | RF-05 a RF-07, RF-10 |
| Seguimiento personal | `lista_obras`, `favoritas` | RF-15, RF-16 |
| Comunidad | `valoraciones`, `resenas`, `comentarios` | RF-11 a RF-14 |
| Importación MAL | `importaciones`, `importacion_errores` | RF-08, RNF-09 |

**Decisiones de diseño principales**

1. **Herencia en el catálogo (tabla por subclase).** Todas las obras comparten título, sinopsis, estado, año, puntuación e imagen. Solo difieren el total (episodios en anime, capítulos y volúmenes en manga/manhwa/manhua). Por eso `obras` es la superclase y `animes` y `mangas` son las subclases. La jerarquía es **disjunta**.
2. **Los roles de usuario no usan herencia.** La ERS define Invitado, Usuario registrado y Administrador, pero el Invitado no se almacena y el Administrador no tiene atributos propios. Es un `ENUM rol_usuario` en `usuarios`; una tabla por subclase habría quedado vacía.
3. **Clave natural de MAL = `(mal_id, es anime)`.** MAL numera anime y manga por separado: el anime 1 y el manga 1 son obras distintas. Un `UNIQUE (mal_id)` rompería la importación (RF-08.1), por eso la unicidad es `(mal_id, tipo = 'anime')`.
4. **Sin atributos derivados.** La media y el número de valoraciones (RF-07, RF-11.3) no se guardan: los calcula la vista `v_obras_resumen`. Así se mantiene la 3FN.
5. **Reglas que un `CHECK` no puede expresar** (límite de 10 géneros, progreso ≤ total) se resuelven con dos triggers pequeños.

---

## 2. Diagrama E/R extendido

Diagrama a nivel lógico: las relaciones N:M ya aparecen como entidades de cruce. Cardinalidad con notación crow's foot: `||` exactamente uno, `|o` cero o uno, `o{` cero o muchos, `|{` uno o muchos. La participación de las entidades débiles (obligatoria) se refleja con `||`.

```mermaid
erDiagram
    USUARIOS ||--o{ USUARIO_GENEROS : "elige"
    GENEROS  ||--o{ USUARIO_GENEROS : "es favorito de"
    OBRAS    ||--o{ OBRA_GENEROS    : "tiene"
    GENEROS  ||--o{ OBRA_GENEROS    : "clasifica"
    OBRAS    ||--o| ANIMES          : "es un (herencia)"
    OBRAS    ||--o| MANGAS          : "es un (herencia)"
    USUARIOS ||--o{ LISTA_OBRAS     : "sigue"
    OBRAS    ||--o{ LISTA_OBRAS     : "aparece en"
    USUARIOS ||--o{ FAVORITAS       : "marca"
    OBRAS    ||--o{ FAVORITAS       : "es marcada"
    USUARIOS ||--o{ VALORACIONES    : "puntua"
    OBRAS    ||--o{ VALORACIONES    : "recibe"
    USUARIOS ||--o{ RESENAS         : "escribe"
    OBRAS    ||--o{ RESENAS         : "tiene"
    RESENAS  ||--o{ COMENTARIOS     : "recibe"
    USUARIOS ||--o{ COMENTARIOS     : "escribe"
    USUARIOS ||--o{ TOKENS_REVOCADOS : "cierra sesion"
    USUARIOS |o--o{ IMPORTACIONES   : "lanza"
    IMPORTACIONES ||--o{ IMPORTACION_ERRORES : "registra"

    USUARIOS {
        bigint id PK
        varchar email UK "unico sin distinguir mayusculas"
        varchar username UK "3-20 car, unico"
        varchar password_hash "bcrypt"
        rol_usuario rol "usuario | admin"
        boolean acepta_privacidad
        boolean mayor_14
        timestamptz creado_en
    }
    GENEROS {
        int id PK
        varchar nombre UK
        int mal_id UK
    }
    USUARIO_GENEROS {
        bigint usuario_id PK, FK
        int genero_id PK, FK
    }
    TOKENS_REVOCADOS {
        uuid jti PK
        bigint usuario_id FK
        timestamptz expira_en
    }
    OBRAS {
        bigint id PK
        int mal_id UK "con es-anime"
        tipo_obra tipo "anime|manga|manhwa|manhua"
        varchar titulo
        varchar titulo_ingles
        varchar titulo_japones
        text sinopsis
        estado_obra estado
        smallint anio
        numeric puntuacion_mal
        int popularidad_miembros
        varchar imagen_url
        timestamptz creado_en
        timestamptz actualizado_en
    }
    ANIMES {
        bigint obra_id PK, FK
        tipo_obra tipo "siempre anime"
        int episodios
        smallint duracion_episodio_min
    }
    MANGAS {
        bigint obra_id PK, FK
        tipo_obra tipo "manga|manhwa|manhua"
        int capitulos
        int volumenes
    }
    OBRA_GENEROS {
        bigint obra_id PK, FK
        int genero_id PK, FK
    }
    LISTA_OBRAS {
        bigint usuario_id PK, FK
        bigint obra_id PK, FK
        estado_lista estado "en_curso|pendiente|completado"
        int progreso
        timestamptz agregada_en
        timestamptz actualizada_en
    }
    FAVORITAS {
        bigint usuario_id PK, FK
        bigint obra_id PK, FK
        timestamptz marcada_en
    }
    VALORACIONES {
        bigint usuario_id PK, FK
        bigint obra_id PK, FK
        smallint puntuacion "1 a 10"
        timestamptz creada_en
        timestamptz actualizada_en
    }
    RESENAS {
        bigint id PK
        bigint usuario_id FK
        bigint obra_id FK
        text texto "50 a 5000 car"
        boolean contiene_spoilers
        timestamptz creada_en
        timestamptz editada_en
    }
    COMENTARIOS {
        bigint id PK
        bigint resena_id FK
        bigint usuario_id FK
        text texto "1 a 1000 car"
        timestamptz creado_en
    }
    IMPORTACIONES {
        bigint id PK
        origen_importacion origen "manual|programada"
        estado_importacion estado
        tipo_obra tipo_filtrado
        bigint lanzada_por FK
        timestamptz iniciada_en
        timestamptz finalizada_en
        int obras_insertadas
        int obras_actualizadas
        int obras_fallidas
    }
    IMPORTACION_ERRORES {
        bigint id PK
        bigint importacion_id FK
        int mal_id
        text detalle
        timestamptz registrado_en
    }
```

**Cardinalidades relevantes**

| Relación | Cardinalidad | Participación |
|---|---|---|
| Usuario – Género favorito | N:M (máx. 10 por usuario) | Opcional en ambos lados |
| Obra – Género | N:M | Una obra puede no tener géneros (datos incompletos de MAL) |
| Obra – Anime / Manga | 1:0..1 (herencia disjunta) | Cada obra debe tener su fila en una subclase (la garantiza el importador) |
| Usuario – Obra (lista, favoritas, valoración) | N:M con atributos propios | Una fila por pareja usuario-obra |
| Usuario – Obra (reseña) | N:M con UNIQUE (1 reseña por pareja) | Opcional |
| Reseña – Comentario | 1:N | Un comentario siempre pertenece a una reseña (`ON DELETE CASCADE`, RF-14.3) |
| Usuario (admin) – Importación | 1:N | Opcional: las programadas no tienen usuario |

### Jerarquía de herencia

```mermaid
classDiagram
    class OBRAS {
        id PK
        mal_id
        tipo
        titulo
        estado
        anio
    }
    class ANIMES {
        obra_id PK FK
        episodios
        duracion_episodio_min
    }
    class MANGAS {
        obra_id PK FK
        tipo manga manhwa manhua
        capitulos
        volumenes
    }
    OBRAS <|-- ANIMES : tipo = anime
    OBRAS <|-- MANGAS : tipo in manga, manhwa, manhua
```

---

## 3. Transformación al modelo relacional y normalización

### 3.1 Reglas de transformación aplicadas

| Elemento del E/R | Resultado relacional |
|---|---|
| Entidad fuerte | Una tabla con clave primaria `BIGINT GENERATED ALWAYS AS IDENTITY` |
| Relación N:M (usuario–género, obra–género) | Tabla de cruce con PK compuesta y dos FK |
| Relación N:M con atributos (lista, valoración, favorita) | Tabla de cruce con PK compuesta `(usuario_id, obra_id)` y los atributos propios |
| Relación 1:N | FK en el lado N (`resenas.obra_id`, `comentarios.resena_id`...) |
| Herencia disjunta | **Tabla por subclase**: `obras` + `animes` + `mangas`, con la PK de la subclase como FK a la superclase |
| Atributo multivaluado (géneros) | Tabla aparte (`generos` + `obra_generos`) |
| Valores cerrados | `CREATE TYPE ... AS ENUM` (6 tipos) |

### 3.2 Esquema relacional

`PK` marca las claves primarias y `FK` las foráneas.

```text
usuarios(PK id, email, username, password_hash, rol, acepta_privacidad, mayor_14, creado_en)
generos(PK id, nombre, mal_id)
usuario_generos(PK/FK usuario_id -> usuarios, PK/FK genero_id -> generos)
tokens_revocados(PK jti, FK usuario_id -> usuarios, expira_en)

obras(PK id, mal_id, tipo, titulo, titulo_ingles, titulo_japones, sinopsis, estado, anio,
      puntuacion_mal, popularidad_miembros, imagen_url, creado_en, actualizado_en)
      UNIQUE (id, tipo)   UNIQUE (mal_id, tipo = 'anime')
animes(PK/FK obra_id, tipo, episodios, duracion_episodio_min)
      FK (obra_id, tipo) -> obras (id, tipo)        CHECK tipo = 'anime'
mangas(PK/FK obra_id, tipo, capitulos, volumenes)
      FK (obra_id, tipo) -> obras (id, tipo)        CHECK tipo IN ('manga','manhwa','manhua')
obra_generos(PK/FK obra_id -> obras, PK/FK genero_id -> generos)

lista_obras(PK/FK usuario_id -> usuarios, PK/FK obra_id -> obras, estado, progreso, agregada_en, actualizada_en)
favoritas(PK/FK usuario_id -> usuarios, PK/FK obra_id -> obras, marcada_en)
valoraciones(PK/FK usuario_id -> usuarios, PK/FK obra_id -> obras, puntuacion, creada_en, actualizada_en)
resenas(PK id, FK usuario_id -> usuarios, FK obra_id -> obras, texto, contiene_spoilers, creada_en, editada_en)
      UNIQUE (usuario_id, obra_id)
comentarios(PK id, FK resena_id -> resenas, FK usuario_id -> usuarios, texto, creado_en)

importaciones(PK id, origen, estado, tipo_filtrado, FK lanzada_por -> usuarios, iniciada_en,
              finalizada_en, obras_insertadas, obras_actualizadas, obras_fallidas)
importacion_errores(PK id, FK importacion_id -> importaciones, mal_id, detalle, registrado_en)
```

### 3.3 Mapeo de la herencia

La superclase `obras` guarda todo lo común y la columna discriminadora `tipo`. Cada subclase guarda solo lo suyo. Para que la base de datos (y no solo la aplicación) garantice la **disyunción**, se usa una FK compuesta:

1. `obras` declara `UNIQUE (id, tipo)`.
2. `animes` y `mangas` incluyen su propia columna `tipo` y la FK `(obra_id, tipo) → obras (id, tipo)`.
3. Cada subclase tiene un `CHECK` sobre `tipo` (`= 'anime'` y `IN ('manga','manhwa','manhua')`).

Con esto, una obra de tipo `manhwa` nunca puede tener una fila en `animes`, ni una de tipo `anime` en `mangas` (pruebas T07 y T08).

La **totalidad** (toda obra tiene su fila de subclase) no se puede expresar de forma declarativa sin triggers diferidos. La garantiza el importador, que inserta la obra y su subclase en la misma transacción.

### 3.4 Justificación de la 3FN

**1FN.** Todos los atributos son atómicos y no hay grupos repetidos. Los géneros, que serían una lista, están en `generos` + tablas de cruce. Los títulos alternativos son dos atributos con nombre propio (inglés y japonés, RF-06.3), no una lista.

**2FN.** Las tablas con clave compuesta solo tienen atributos que dependen de la clave completa:

- `lista_obras`: `estado` y `progreso` dependen de `(usuario_id, obra_id)`, no solo del usuario o de la obra.
- `valoraciones` (`puntuacion`) y `favoritas` (`marcada_en`) siguen el mismo patrón.
- `usuario_generos` y `obra_generos` no tienen atributos fuera de la clave.

El resto de tablas tiene clave simple, así que 2FN se cumple trivialmente.

**3FN.** No hay dependencias transitivas entre atributos no clave:

- `usuarios`: ningún atributo se deduce de otro (`rol` no determina nada más).
- `obras`: la media de valoraciones y su número **no** se almacenan; se calculan en `v_obras_resumen`. Guardarlos habría creado una dependencia con `valoraciones` y anomalías de actualización.
- Los datos del género (`nombre`) están en `generos` y no repetidos en las obras.
- `resenas` y `comentarios` guardan `usuario_id`, no el nombre ni el email del autor.
- `importaciones.lanzada_por` referencia al usuario; no copia su nombre.

**Redundancia deliberada y controlada.** La columna `tipo` aparece en `obras` y se repite en `animes` / `mangas`. Es la técnica de la FK compuesta de §3.3: el valor es idéntico por construcción (la FK lo obliga), por lo que no puede producir anomalías de actualización. Es la única repetición del diseño.

### 3.5 Integridad adicional

| Regla de la ERS | Mecanismo |
|---|---|
| RF-01.1/.2 email y usuario únicos sin distinguir mayúsculas | `UNIQUE INDEX` sobre `lower(email)` y `lower(username)` |
| RF-01.4 consentimiento obligatorio | `CHECK (acepta_privacidad AND mayor_14)` |
| RF-04.1 máximo 10 géneros | Trigger `trg_limitar_generos_usuario` |
| RF-08.1 sin obras duplicadas | `UNIQUE INDEX ux_obras_mal (mal_id, (tipo = 'anime'))` |
| RF-08.7 una sola importación en curso | Índice único parcial `ux_importacion_en_curso` |
| RF-11.1 puntuación 1–10 | `CHECK` |
| RF-11.2 / RF-12.2 una valoración / reseña por usuario y obra | PK compuesta / `UNIQUE (usuario_id, obra_id)` |
| RF-12.1 / RF-13.1 longitud de textos | `CHECK (char_length(...))` |
| RF-14.3 borrar reseña borra comentarios | `ON DELETE CASCADE` |
| RF-15.2 / RF-15.3 progreso ≤ total y autocompletado | Trigger `trg_lista_validar_progreso` |
| RNF-05 borrado de cuenta con todos sus datos | `ON DELETE CASCADE` desde `usuarios` en todas las tablas de actividad |

---

## 4. Diccionario de datos

Solo se describen las columnas críticas. Todos los identificadores son `BIGINT` autogenerados (`GENERATED ALWAYS AS IDENTITY`), salvo `generos.id` (`INTEGER`) y `tokens_revocados.jti` (`UUID`).

### Tipos enumerados

| Tipo | Valores | Uso |
|---|---|---|
| `rol_usuario` | `usuario`, `admin` | `usuarios.rol` |
| `tipo_obra` | `anime`, `manga`, `manhwa`, `manhua` | `obras.tipo`, subclases, `importaciones.tipo_filtrado` |
| `estado_obra` | `en_emision`, `finalizado`, `proximamente` | `obras.estado` (filtro RF-06) |
| `estado_lista` | `en_curso`, `pendiente`, `completado` | `lista_obras.estado` (viendo/leyendo = `en_curso`) |
| `origen_importacion` | `manual`, `programada` | `importaciones.origen` |
| `estado_importacion` | `en_curso`, `completada`, `fallida` | `importaciones.estado` |

### Tablas

**`usuarios`** — cuentas de la aplicación (RF-01, RF-02).
`email` (único sin distinguir mayúsculas, validado con regex), `username` (3-20 caracteres `[A-Za-z0-9_]`, único), `password_hash` (solo hash bcrypt, nunca texto plano, RNF-03), `rol`, `acepta_privacidad` y `mayor_14` (solo pueden ser `true`, RNF-05).

**`generos`** — catálogo de géneros. `mal_id` permite casar con los géneros que devuelve MAL en la importación.

**`usuario_generos`** — géneros favoritos (RF-04). Alimenta las recomendaciones de RF-09.

**`tokens_revocados`** — lista de `jti` de JWT invalidados al cerrar sesión (RF-03). `expira_en` permite borrar los caducados.

**`obras`** — superclase del catálogo.
`mal_id` (identificador en MAL, único junto con "es anime"), `tipo` (discriminador de la herencia), `titulo`, `titulo_ingles` y `titulo_japones` (se buscan los tres, RF-06), `estado`, `anio`, `puntuacion_mal` (0–10), `popularidad_miembros` (miembros en MAL, criterio de RF-10), `imagen_url`.

**`animes`** — subclase. `episodios` es `NULL` si se desconoce o sigue en emisión (sin límite de progreso, RF-15.2).

**`mangas`** — subclase de manga, manhwa y manhua. `capitulos` es `NULL` si se desconoce o sigue en publicación.

**`obra_generos`** — géneros de cada obra (RF-06 filtro por género, RF-09).

**`lista_obras`** — lista personal (RF-15). `estado` y `progreso` los valida el trigger: el progreso no supera `episodios` / `capitulos`; al llegar al total pasa a `completado` y al marcar `completado` el progreso se fija al total.

**`favoritas`** — obras favoritas (RF-16). `marcada_en` ordena la sección del perfil.

**`valoraciones`** — puntuación de 1 a 10 con PK `(usuario_id, obra_id)`, una por usuario y obra (RF-11). La media se obtiene con la vista `v_obras_resumen`.

**`resenas`** — reseñas (RF-12, RF-14). `texto` entre 50 y 5000 caracteres, `contiene_spoilers` para ocultarla en la interfaz, `editada_en` no nulo cuando se ha editado (se muestra "editada"). El saneado de HTML (RNF-04) se hace en el backend antes de insertar.

**`comentarios`** — comentarios en reseñas (RF-13). `texto` entre 1 y 1000 caracteres sin contar espacios laterales.

**`importaciones`** — registro de cada ejecución del importador (RF-08.6): inicio, fin, insertadas, actualizadas y fallidas. `lanzada_por` es `NULL` en las programadas y pasa a `NULL` (`ON DELETE SET NULL`) si se borra el admin, para no perder el histórico.

**`importacion_errores`** — registros descartados por no pasar la validación de esquema (RF-08.3), con su `mal_id` y el motivo.

### Vista

**`v_obras_resumen`** — `obras` + `valoracion_media` (2 decimales) + `num_valoraciones`. La usa el listado, la ficha y el ranking por puntuación de Jinkosho.

### Índices principales (RNF-01)

| Índice | Para qué |
|---|---|
| `ix_obras_titulo_trgm`, `ix_obras_ingles_trgm`, `ix_obras_japones_trgm` (GIN, `pg_trgm`) | Búsqueda parcial sin tildes ni mayúsculas (RF-06). La prueba T19 y el plan de ejecución muestran su uso |
| `ix_obras_tipo_titulo`, `ix_obras_estado`, `ix_obras_anio` | Listado y filtros (RF-05, RF-06) |
| `ix_obras_puntuacion`, `ix_obras_popularidad` | Ranking de populares (RF-10) |
| `ix_obra_generos_genero`, `ix_usuario_generos_genero` | FK y recomendaciones por género (RF-09) |
| `ix_lista_obras_usuario_estado`, `ix_lista_obras_obra` | Lista filtrada por estado (RF-15.4) y FK |
| `ix_valoraciones_obra` | Media por obra |
| `ix_resenas_obra_fecha`, `ix_comentarios_resena_fecha` | Reseñas y comentarios paginados en orden (RF-07.2, RF-13.3) |
| `ix_favoritas_usuario_fecha` | Favoritas ordenadas por fecha (RF-16.2) |
| `ux_usuarios_email`, `ux_usuarios_username`, `ux_obras_mal`, `ux_importacion_en_curso` | Unicidad (ver §3.5) |

---

## 5. Evidencia de implementación SQL

**Script:** [`DB/init.sql`](../DB/init.sql). Contiene `DROP ... IF EXISTS` de todas las tablas, funciones y tipos, 6 `ENUM`, 15 tablas, restricciones `NOT NULL` / `UNIQUE` / `CHECK`, claves foráneas con `ON DELETE`, 2 triggers, la vista, 27 índices explícitos (además de los de PK y UNIQUE) y datos de prueba. Se ejecuta en una transacción: si algo falla, no queda nada a medias. Se puede lanzar varias veces seguidas.

### Cómo ejecutarlo

```bash
# Con el entorno Docker de la Sesión 8 (borra el volumen para que init.sql se ejecute)
docker compose down -v
docker compose up --build -d

# O sobre una base ya creada
docker exec -i jinkosho_db psql -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 < DB/init.sql

# Pruebas de integridad (opcional)
docker exec -i jinkosho_db psql -U "$DB_USER" -d "$DB_NAME" < DB/tests_integridad.sql
```

> **Compatibilidad con la PoC de la Sesión 8.** `init.sql` sustituye a `database/init/01_poc.sql`: la tabla `obras` mantiene las columnas `id`, `titulo`, `tipo` y `anio`, y las mismas 6 obras de prueba, por lo que `GET /api/obras` sigue funcionando. En `docker-compose.yml` hay que montar `./DB/init.sql` en `/docker-entrypoint-initdb.d/` en lugar del archivo anterior (y no dejar los dos, o se ejecutarían ambos).

### Pruebas de integridad ejecutadas

`DB/tests_integridad.sql` comprueba las reglas de la ERS dentro de una transacción con `ROLLBACK`. Resultado de la ejecución (PostgreSQL 16):

| Prueba | Regla | Resultado |
|---|---|---|
| T02 | Email repetido con otras mayúsculas | Rechazado (`ux_usuarios_email`) |
| T03 | Registro sin aceptar la privacidad | Rechazado (`ck_usuarios_consentimientos`) |
| T04 | Username con caracteres no válidos | Rechazado (`ck_usuarios_username`) |
| T05 | `mal_id` repetido en el mismo espacio de MAL | Rechazado (`ux_obras_mal`) |
| T06 | Mismo `mal_id` como anime y como manga | Permitido |
| T07 | Fila en `animes` para una obra que es manga | Rechazado (FK compuesta) |
| T08 | Tipo `anime` en `mangas` | Rechazado (`ck_mangas_tipo`) |
| T09 | Progreso 26 en un anime de 25 episodios | Rechazado (trigger) |
| T10 | Progreso = total | El estado pasa a `completado` |
| T11 | Estado `completado` con progreso 0 | Progreso = total (64) |
| T12 | Obra en emisión sin total | Sin límite de progreso |
| T13 | Valoración 11 / valoración 8 | Rechazada / media 8,00 con 1 valoración |
| T14 | Reseña de 5 caracteres | Rechazada (`ck_resenas_texto`) |
| T15 | Segunda reseña del mismo usuario y obra | Rechazada (`uq_resenas_usuario_obra`) |
| T16 | Comentario vacío | Rechazado (`ck_comentarios_texto`) |
| T17 | Undécimo género favorito | Rechazado (trigger) |
| T18 | Segunda importación en curso | Rechazada (`ux_importacion_en_curso`) |
| T19 | Búsqueda `shingeki` | Encuentra «Shingeki no Kyojin» usando el índice GIN |
| T20 | Borrar usuario (RGPD) | Lista, valoraciones, reseñas, comentarios y géneros a 0 |
| T21 | Borrar obra | Su fila de subclase desaparece |

> **Pendiente para la entrega:** añadir aquí las capturas de la ejecución en vuestro contenedor `postgres:17-alpine` (`docker compose ps`, salida de `init.sql` y de `tests_integridad.sql`) en `DOCS/img/`.

---

## 6. Diagrama de clases UML de persistencia (opcional)

Equivalente al diseño relacional, tipado para el backend (TypeScript / Node.js). Las flechas son las relaciones de navegación entre objetos; la herencia refleja la tabla por subclase.

```mermaid
classDiagram
    class Usuario {
        +bigint id
        +string email
        +string username
        +string passwordHash
        +RolUsuario rol
        +boolean aceptaPrivacidad
        +boolean mayor14
        +Date creadoEn
        +Genero[] generosFavoritos
    }
    class Genero {
        +number id
        +string nombre
        +number malId
    }
    class Obra {
        <<abstract>>
        +bigint id
        +number malId
        +TipoObra tipo
        +string titulo
        +string? tituloIngles
        +string? tituloJapones
        +string? sinopsis
        +EstadoObra estado
        +number? anio
        +number? puntuacionMal
        +number? popularidadMiembros
        +string? imagenUrl
        +Genero[] generos
        +total() number
    }
    class Anime {
        +number? episodios
        +number? duracionEpisodioMin
    }
    class Manga {
        +number? capitulos
        +number? volumenes
    }
    class EntradaLista {
        +EstadoLista estado
        +number progreso
        +Date agregadaEn
        +Date actualizadaEn
    }
    class Favorita {
        +Date marcadaEn
    }
    class Valoracion {
        +number puntuacion
        +Date creadaEn
    }
    class Resena {
        +bigint id
        +string texto
        +boolean contieneSpoilers
        +Date creadaEn
        +Date? editadaEn
    }
    class Comentario {
        +bigint id
        +string texto
        +Date creadoEn
    }
    class Importacion {
        +bigint id
        +OrigenImportacion origen
        +EstadoImportacion estado
        +Date iniciadaEn
        +Date? finalizadaEn
        +number obrasInsertadas
        +number obrasActualizadas
        +number obrasFallidas
    }
    class ImportacionError {
        +bigint id
        +number? malId
        +string detalle
    }

    Obra <|-- Anime
    Obra <|-- Manga
    Usuario "1" --> "0..*" EntradaLista : lista
    Obra "1" <-- "0..*" EntradaLista : obra
    Usuario "1" --> "0..*" Favorita : favoritas
    Obra "1" <-- "0..*" Favorita : obra
    Usuario "1" --> "0..*" Valoracion : valoraciones
    Obra "1" <-- "0..*" Valoracion : obra
    Usuario "1" --> "0..*" Resena : escribe
    Obra "1" --> "0..*" Resena : resenas
    Resena "1" --> "0..*" Comentario : comentarios
    Usuario "1" --> "0..*" Comentario : escribe
    Usuario "0..1" --> "0..*" Importacion : lanza
    Importacion "1" --> "0..*" ImportacionError : errores
    Usuario "0..*" --> "0..*" Genero : favoritos
    Obra "0..*" --> "0..*" Genero : generos
```

> Si el equipo pasa de `pg` a Prisma (como indica la Sesión 4), `schema.prisma` no puede describir por sí solo los índices por expresión (`ux_obras_mal`, los GIN con `unaccent`), el índice parcial `ux_importacion_en_curso` ni los triggers. Lo recomendable es mantener `DB/init.sql` como fuente de verdad y generar el esquema con `prisma db pull`, o añadir ese SQL a una migración manual.

---

## 7. Trazabilidad ERS → base de datos

| RF | Tablas / mecanismos |
|---|---|
| RF-01, RF-02 | `usuarios` (índices únicos en minúsculas, checks) |
| RF-03 | `tokens_revocados` |
| RF-04 | `usuario_generos`, `generos`, trigger de límite |
| RF-05, RF-06, RF-07 | `obras`, `animes`, `mangas`, `obra_generos`, índices GIN, `v_obras_resumen` |
| RF-08 | `obras` (`ux_obras_mal`), `importaciones`, `importacion_errores` |
| RF-09 | `usuario_generos`, `obra_generos`, `lista_obras` (para excluir las ya añadidas) |
| RF-10 | `obras.popularidad_miembros`, `obras.puntuacion_mal`, `v_obras_resumen` |
| RF-11 | `valoraciones` |
| RF-12, RF-13, RF-14 | `resenas`, `comentarios` (`ON DELETE CASCADE`) |
| RF-15 | `lista_obras`, trigger de progreso |
| RF-16 | `favoritas` |
| RNF-01 | Índices de §4 |
| RNF-04 | Sin SQL concatenado: el script solo define el esquema; el backend usa consultas parametrizadas |
| RNF-05 | `ON DELETE CASCADE` desde `usuarios`; solo se guardan email, username, hash y actividad |
| RNF-09 | El catálogo vive en `obras`; las peticiones de usuarios nunca consultan MAL |

**Fuera de la base de datos, por diseño:** el límite de intentos de login (RF-02.3) lo aplica `express-rate-limit` en memoria, y la caché del ranking (RF-10.3) también está en memoria del backend (Sesión 8).
