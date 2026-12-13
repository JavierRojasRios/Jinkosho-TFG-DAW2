-- =============================================================================
-- Jinkosho - DB/init.sql
-- Script completo de creación de la base de datos (PostgreSQL 16 / 17)
-- Proyecto Intermodular 2.º DAW - Sesión 9
--
-- Re-ejecutable: elimina y vuelve a crear todo el esquema.
-- Uso:  psql -v ON_ERROR_STOP=1 -U <usuario> -d <bd> -f DB/init.sql
-- En Docker se ejecuta solo la primera vez que se crea el volumen
-- (/docker-entrypoint-initdb.d). Para relanzarlo: docker compose down -v
--
-- Trazabilidad: cada tabla indica los RF/RNF de la ERS que soporta.
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- 0. EXTENSIONES (búsqueda parcial sin tildes ni mayúsculas, RF-06)
-- -----------------------------------------------------------------------------
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS unaccent;

-- -----------------------------------------------------------------------------
-- 1. LIMPIEZA (DROP ... IF EXISTS) para poder relanzar el script
-- -----------------------------------------------------------------------------
DROP VIEW  IF EXISTS v_obras_resumen;

DROP TABLE IF EXISTS
    importacion_errores,
    importaciones,
    tokens_revocados,
    comentarios,
    resenas,
    valoraciones,
    favoritas,
    lista_obras,
    obra_generos,
    usuario_generos,
    mangas,
    animes,
    obras,
    generos,
    usuarios
CASCADE;

DROP FUNCTION IF EXISTS fn_limitar_generos_usuario();
DROP FUNCTION IF EXISTS fn_lista_validar_progreso();
DROP FUNCTION IF EXISTS f_unaccent(text);

DROP TYPE IF EXISTS estado_importacion;
DROP TYPE IF EXISTS origen_importacion;
DROP TYPE IF EXISTS estado_lista;
DROP TYPE IF EXISTS estado_obra;
DROP TYPE IF EXISTS tipo_obra;
DROP TYPE IF EXISTS rol_usuario;

-- -----------------------------------------------------------------------------
-- 2. TIPOS ENUMERADOS (campos con valores cerrados)
-- -----------------------------------------------------------------------------
CREATE TYPE rol_usuario        AS ENUM ('usuario', 'admin');                       -- 5.1.5 (Invitado = sin sesión, no se almacena)
CREATE TYPE tipo_obra          AS ENUM ('anime', 'manga', 'manhwa', 'manhua');     -- RF-05
CREATE TYPE estado_obra        AS ENUM ('en_emision', 'finalizado', 'proximamente'); -- RF-06
CREATE TYPE estado_lista       AS ENUM ('en_curso', 'pendiente', 'completado');    -- RF-15 (viendo/leyendo, pendiente, completado)
CREATE TYPE origen_importacion AS ENUM ('manual', 'programada');                   -- RF-08
CREATE TYPE estado_importacion AS ENUM ('en_curso', 'completada', 'fallida');      -- RF-08

-- -----------------------------------------------------------------------------
-- 3. FUNCIÓN AUXILIAR
-- unaccent() no es IMMUTABLE, así que no se puede usar en un índice. Esta
-- envoltura (patrón habitual) lo permite y habilita el índice GIN de RF-06.
-- -----------------------------------------------------------------------------
CREATE FUNCTION f_unaccent(text) RETURNS text
    LANGUAGE sql IMMUTABLE PARALLEL SAFE STRICT
    AS $$ SELECT public.unaccent('public.unaccent', $1) $$;

-- -----------------------------------------------------------------------------
-- 4. USUARIOS Y PERFILES (RF-01 a RF-04, RNF-03, RNF-05)
-- -----------------------------------------------------------------------------
CREATE TABLE usuarios (
    id                  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    email               VARCHAR(254) NOT NULL,
    username            VARCHAR(20)  NOT NULL,
    password_hash       VARCHAR(100) NOT NULL,                 -- bcrypt (60 car.), nunca texto plano
    rol                 rol_usuario  NOT NULL DEFAULT 'usuario',
    acepta_privacidad   BOOLEAN      NOT NULL,
    mayor_14            BOOLEAN      NOT NULL,
    creado_en           TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT ck_usuarios_email
        CHECK (email ~* '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'),
    CONSTRAINT ck_usuarios_username
        CHECK (username ~ '^[A-Za-z0-9_]{3,20}$'),
    CONSTRAINT ck_usuarios_consentimientos
        CHECK (acepta_privacidad AND mayor_14)                 -- RF-01.4
);
-- Unicidad sin distinguir mayúsculas (RF-01.1 y RF-01.2); también sirve para el login (RF-02)
CREATE UNIQUE INDEX ux_usuarios_email    ON usuarios (lower(email));
CREATE UNIQUE INDEX ux_usuarios_username ON usuarios (lower(username));

CREATE TABLE generos (
    id      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre  VARCHAR(50) NOT NULL,
    mal_id  INTEGER,
    CONSTRAINT uq_generos_nombre UNIQUE (nombre),
    CONSTRAINT uq_generos_mal_id UNIQUE (mal_id)
);

-- N:M usuario <-> género favorito (RF-04). Máximo 10 por usuario (trigger más abajo).
CREATE TABLE usuario_generos (
    usuario_id  BIGINT  NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    genero_id   INTEGER NOT NULL REFERENCES generos (id)  ON DELETE CASCADE,
    PRIMARY KEY (usuario_id, genero_id)
);
CREATE INDEX ix_usuario_generos_genero ON usuario_generos (genero_id);

-- Lista de tokens JWT revocados al cerrar sesión (RF-03)
CREATE TABLE tokens_revocados (
    jti         UUID PRIMARY KEY,
    usuario_id  BIGINT      NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    expira_en   TIMESTAMPTZ NOT NULL
);
CREATE INDEX ix_tokens_revocados_usuario ON tokens_revocados (usuario_id);
CREATE INDEX ix_tokens_revocados_expira  ON tokens_revocados (expira_en);   -- limpieza de caducados

-- -----------------------------------------------------------------------------
-- 5. CATÁLOGO (RF-05 a RF-08, RF-10) - JERARQUÍA DE HERENCIA "tabla por subclase"
--    obras (superclase)  ->  animes | mangas (manga, manhwa, manhua)
--    Disjunta: una obra no puede estar en las dos subtablas (lo garantiza la FK
--    compuesta (obra_id, tipo) junto con el CHECK sobre tipo de cada subtabla).
-- -----------------------------------------------------------------------------
CREATE TABLE obras (
    id                    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    mal_id                INTEGER      NOT NULL,
    tipo                  tipo_obra    NOT NULL,
    titulo                VARCHAR(300) NOT NULL,
    titulo_ingles         VARCHAR(300),
    titulo_japones        VARCHAR(300),
    sinopsis              TEXT,
    estado                estado_obra  NOT NULL,
    anio                  SMALLINT,
    puntuacion_mal        NUMERIC(4,2),
    popularidad_miembros  INTEGER,                              -- nº de miembros en MAL (RF-10)
    imagen_url            VARCHAR(500),
    creado_en             TIMESTAMPTZ  NOT NULL DEFAULT now(),
    actualizado_en        TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT ck_obras_anio         CHECK (anio IS NULL OR anio BETWEEN 1900 AND 2100),
    CONSTRAINT ck_obras_puntuacion   CHECK (puntuacion_mal IS NULL OR puntuacion_mal BETWEEN 0 AND 10),
    CONSTRAINT ck_obras_popularidad  CHECK (popularidad_miembros IS NULL OR popularidad_miembros >= 0),
    -- Necesaria como destino de la FK compuesta de las subclases
    CONSTRAINT uq_obras_id_tipo      UNIQUE (id, tipo)
);
-- MAL numera por separado anime y manga (el anime 1 y el manga 1 son obras distintas),
-- así que la clave natural es (mal_id, "es anime"). Evita duplicados en el upsert (RF-08.1).
CREATE UNIQUE INDEX ux_obras_mal ON obras (mal_id, (tipo = 'anime'));

CREATE TABLE animes (
    obra_id                BIGINT    PRIMARY KEY,
    tipo                   tipo_obra NOT NULL DEFAULT 'anime',
    episodios              INTEGER,                              -- NULL = desconocido / en emisión
    duracion_episodio_min  SMALLINT,
    CONSTRAINT ck_animes_tipo       CHECK (tipo = 'anime'),
    CONSTRAINT ck_animes_episodios  CHECK (episodios IS NULL OR episodios >= 0),
    CONSTRAINT ck_animes_duracion   CHECK (duracion_episodio_min IS NULL OR duracion_episodio_min > 0),
    CONSTRAINT fk_animes_obra FOREIGN KEY (obra_id, tipo)
        REFERENCES obras (id, tipo) ON DELETE CASCADE
);

CREATE TABLE mangas (
    obra_id    BIGINT    PRIMARY KEY,
    tipo       tipo_obra NOT NULL,                               -- manga | manhwa | manhua
    capitulos  INTEGER,                                          -- NULL = desconocido / en publicación
    volumenes  INTEGER,
    CONSTRAINT ck_mangas_tipo       CHECK (tipo IN ('manga', 'manhwa', 'manhua')),
    CONSTRAINT ck_mangas_capitulos  CHECK (capitulos IS NULL OR capitulos >= 0),
    CONSTRAINT ck_mangas_volumenes  CHECK (volumenes IS NULL OR volumenes >= 0),
    CONSTRAINT fk_mangas_obra FOREIGN KEY (obra_id, tipo)
        REFERENCES obras (id, tipo) ON DELETE CASCADE
);

-- N:M obra <-> género
CREATE TABLE obra_generos (
    obra_id    BIGINT  NOT NULL REFERENCES obras (id)   ON DELETE CASCADE,
    genero_id  INTEGER NOT NULL REFERENCES generos (id) ON DELETE RESTRICT,   -- no se borra un género en uso
    PRIMARY KEY (obra_id, genero_id)
);
CREATE INDEX ix_obra_generos_genero ON obra_generos (genero_id);              -- filtro por género y recomendaciones

-- Índices de listado, filtros y ranking (RF-05, RF-06, RF-10, RNF-01)
CREATE INDEX ix_obras_tipo_titulo      ON obras (tipo, titulo);
CREATE INDEX ix_obras_estado           ON obras (estado);
CREATE INDEX ix_obras_anio             ON obras (anio);
CREATE INDEX ix_obras_puntuacion       ON obras (puntuacion_mal DESC NULLS LAST);
CREATE INDEX ix_obras_popularidad      ON obras (popularidad_miembros DESC NULLS LAST);
-- Búsqueda parcial, sin tildes ni mayúsculas, en título original, inglés y japonés (RF-06.2 y RF-06.3)
CREATE INDEX ix_obras_titulo_trgm   ON obras USING gin (lower(f_unaccent(titulo))         gin_trgm_ops);
CREATE INDEX ix_obras_ingles_trgm   ON obras USING gin (lower(f_unaccent(titulo_ingles))  gin_trgm_ops);
CREATE INDEX ix_obras_japones_trgm  ON obras USING gin (lower(f_unaccent(titulo_japones)) gin_trgm_ops);

-- -----------------------------------------------------------------------------
-- 6. SEGUIMIENTO PERSONAL (RF-15, RF-16)
-- -----------------------------------------------------------------------------
CREATE TABLE lista_obras (
    usuario_id     BIGINT       NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    obra_id        BIGINT       NOT NULL REFERENCES obras (id)    ON DELETE CASCADE,
    estado         estado_lista NOT NULL DEFAULT 'pendiente',
    progreso       INTEGER      NOT NULL DEFAULT 0,
    agregada_en    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    actualizada_en TIMESTAMPTZ  NOT NULL DEFAULT now(),
    PRIMARY KEY (usuario_id, obra_id),                       -- una sola vez por usuario (RF-15.1)
    CONSTRAINT ck_lista_progreso CHECK (progreso >= 0)       -- RF-15.2
);
CREATE INDEX ix_lista_obras_obra           ON lista_obras (obra_id);
CREATE INDEX ix_lista_obras_usuario_estado ON lista_obras (usuario_id, estado);

CREATE TABLE favoritas (
    usuario_id  BIGINT      NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    obra_id     BIGINT      NOT NULL REFERENCES obras (id)    ON DELETE CASCADE,
    marcada_en  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (usuario_id, obra_id)                        -- idempotente con ON CONFLICT DO NOTHING (RF-16.1)
);
CREATE INDEX ix_favoritas_obra            ON favoritas (obra_id);
CREATE INDEX ix_favoritas_usuario_fecha   ON favoritas (usuario_id, marcada_en DESC);  -- RF-16.2

-- -----------------------------------------------------------------------------
-- 7. COMUNIDAD Y OPINIONES (RF-11 a RF-14)
-- -----------------------------------------------------------------------------
CREATE TABLE valoraciones (
    usuario_id      BIGINT      NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    obra_id         BIGINT      NOT NULL REFERENCES obras (id)    ON DELETE CASCADE,
    puntuacion      SMALLINT    NOT NULL,
    creada_en       TIMESTAMPTZ NOT NULL DEFAULT now(),
    actualizada_en  TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (usuario_id, obra_id),                       -- una valoración por usuario y obra (RF-11.2)
    CONSTRAINT ck_valoraciones_puntuacion CHECK (puntuacion BETWEEN 1 AND 10)   -- RF-11.1
);
CREATE INDEX ix_valoraciones_obra ON valoraciones (obra_id);                    -- media por obra (RF-11.3)

CREATE TABLE resenas (
    id                 BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    usuario_id         BIGINT      NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    obra_id            BIGINT      NOT NULL REFERENCES obras (id)    ON DELETE CASCADE,
    texto              TEXT        NOT NULL,
    contiene_spoilers  BOOLEAN     NOT NULL DEFAULT FALSE,
    creada_en          TIMESTAMPTZ NOT NULL DEFAULT now(),
    editada_en         TIMESTAMPTZ,                           -- NOT NULL => se muestra "editada" (RF-14.2)
    CONSTRAINT uq_resenas_usuario_obra UNIQUE (usuario_id, obra_id),   -- RF-12.2
    CONSTRAINT ck_resenas_texto CHECK (char_length(texto) BETWEEN 50 AND 5000)  -- RF-12.1
);
CREATE INDEX ix_resenas_obra_fecha ON resenas (obra_id, creada_en DESC);        -- ficha de obra (RF-07.2)

CREATE TABLE comentarios (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    resena_id   BIGINT      NOT NULL REFERENCES resenas (id)  ON DELETE CASCADE,   -- RF-14.3
    usuario_id  BIGINT      NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
    texto       TEXT        NOT NULL,
    creado_en   TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT ck_comentarios_texto CHECK (char_length(btrim(texto)) BETWEEN 1 AND 1000)  -- RF-13.1
);
CREATE INDEX ix_comentarios_resena_fecha ON comentarios (resena_id, creado_en ASC);       -- RF-13.3
CREATE INDEX ix_comentarios_usuario      ON comentarios (usuario_id);

-- -----------------------------------------------------------------------------
-- 8. IMPORTACIÓN DESDE MAL (RF-08, RNF-09)
-- -----------------------------------------------------------------------------
CREATE TABLE importaciones (
    id                 BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    origen             origen_importacion NOT NULL,
    estado             estado_importacion NOT NULL DEFAULT 'en_curso',
    tipo_filtrado      tipo_obra,                                  -- NULL = todos los tipos
    lanzada_por        BIGINT REFERENCES usuarios (id) ON DELETE SET NULL,   -- conserva el histórico si se borra el admin
    iniciada_en        TIMESTAMPTZ NOT NULL DEFAULT now(),
    finalizada_en      TIMESTAMPTZ,
    obras_insertadas   INTEGER NOT NULL DEFAULT 0,
    obras_actualizadas INTEGER NOT NULL DEFAULT 0,
    obras_fallidas     INTEGER NOT NULL DEFAULT 0,
    CONSTRAINT ck_import_contadores CHECK (obras_insertadas >= 0 AND obras_actualizadas >= 0 AND obras_fallidas >= 0),
    CONSTRAINT ck_import_fechas     CHECK (finalizada_en IS NULL OR finalizada_en >= iniciada_en),
    CONSTRAINT ck_import_fin_estado CHECK ((estado = 'en_curso') = (finalizada_en IS NULL)),
    CONSTRAINT ck_import_programada CHECK (origen = 'manual' OR lanzada_por IS NULL)
);
CREATE INDEX ix_importaciones_lanzada_por ON importaciones (lanzada_por);
CREATE INDEX ix_importaciones_inicio      ON importaciones (iniciada_en DESC);
-- Solo puede haber una importación en curso (RF-08.7): índice único parcial sobre una constante
CREATE UNIQUE INDEX ux_importacion_en_curso ON importaciones ((TRUE)) WHERE estado = 'en_curso';

CREATE TABLE importacion_errores (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    importacion_id  BIGINT      NOT NULL REFERENCES importaciones (id) ON DELETE CASCADE,
    mal_id          INTEGER,
    detalle         TEXT        NOT NULL,
    registrado_en   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_import_errores_importacion ON importacion_errores (importacion_id);

-- -----------------------------------------------------------------------------
-- 9. REGLAS DE NEGOCIO QUE UN CHECK NO PUEDE EXPRESAR (TRIGGERS)
-- -----------------------------------------------------------------------------

-- RF-04.1: como máximo 10 géneros favoritos por usuario
CREATE FUNCTION fn_limitar_generos_usuario() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    IF (SELECT count(*) FROM usuario_generos WHERE usuario_id = NEW.usuario_id) >= 10 THEN
        RAISE EXCEPTION 'Un usuario puede tener como máximo 10 géneros favoritos'
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_limitar_generos_usuario
    BEFORE INSERT ON usuario_generos
    FOR EACH ROW EXECUTE FUNCTION fn_limitar_generos_usuario();

-- RF-15.2 y RF-15.3: el progreso no supera el total de episodios/capítulos;
-- completar la obra fija el progreso al total y llegar al total completa la obra.
CREATE FUNCTION fn_lista_validar_progreso() RETURNS trigger
    LANGUAGE plpgsql AS $$
DECLARE
    v_total INTEGER;
BEGIN
    SELECT COALESCE(a.episodios, m.capitulos)
      INTO v_total
      FROM obras o
      LEFT JOIN animes a ON a.obra_id = o.id
      LEFT JOIN mangas m ON m.obra_id = o.id
     WHERE o.id = NEW.obra_id;

    IF v_total IS NOT NULL THEN
        IF NEW.progreso > v_total THEN
            RAISE EXCEPTION 'El progreso (%) no puede superar el total de la obra (%)', NEW.progreso, v_total
                USING ERRCODE = 'check_violation';
        END IF;
        IF NEW.estado = 'completado' THEN
            NEW.progreso := v_total;
        ELSIF v_total > 0 AND NEW.progreso = v_total
              AND (TG_OP = 'INSERT' OR NEW.progreso IS DISTINCT FROM OLD.progreso) THEN
            NEW.estado := 'completado';
        END IF;
    END IF;

    NEW.actualizada_en := now();
    RETURN NEW;
END $$;

CREATE TRIGGER trg_lista_validar_progreso
    BEFORE INSERT OR UPDATE ON lista_obras
    FOR EACH ROW EXECUTE FUNCTION fn_lista_validar_progreso();

-- -----------------------------------------------------------------------------
-- 10. VISTA: obra + valoración media y nº de valoraciones (RF-05, RF-07, RF-11.3)
-- La media NO se guarda en obras: se calcula aquí para mantener la 3FN.
-- -----------------------------------------------------------------------------
CREATE VIEW v_obras_resumen AS
SELECT o.*,
       round(avg(v.puntuacion), 2) AS valoracion_media,
       count(v.puntuacion)         AS num_valoraciones
  FROM obras o
  LEFT JOIN valoraciones v ON v.obra_id = o.id
 GROUP BY o.id;

-- -----------------------------------------------------------------------------
-- 11. DATOS INICIALES (solo desarrollo; el importador los actualiza por mal_id)
-- -----------------------------------------------------------------------------
INSERT INTO generos (nombre, mal_id) VALUES
    ('Acción', 1), ('Aventura', 2), ('Vanguardia', 5), ('Premiado', 46),
    ('Comedia', 4), ('Drama', 8), ('Fantasía', 10), ('Gourmet', 47),
    ('Terror', 14), ('Misterio', 7), ('Romance', 22), ('Ciencia ficción', 24),
    ('Recuentos de la vida', 36), ('Deportes', 30), ('Sobrenatural', 37), ('Suspense', 41);

-- Mismas 6 obras de la PoC de la Sesión 8 (el mal_id de "Tales of Demons and Gods" es provisional)
INSERT INTO obras (mal_id, tipo, titulo, estado, anio) VALUES
    (16498,     'anime',  'Shingeki no Kyojin',            'finalizado',  2013),
    (21,        'anime',  'One Piece',                     'en_emision',  1999),
    (5114,      'anime',  'Fullmetal Alchemist: Brotherhood', 'finalizado', 2009),
    (2,         'manga',  'Berserk',                       'en_emision',  1989),
    (121496,    'manhwa', 'Solo Leveling',                 'finalizado',  2018),
    (900000001, 'manhua', 'Tales of Demons and Gods',      'en_emision',  2015);

INSERT INTO animes (obra_id, episodios)
SELECT o.id, v.episodios
  FROM (VALUES (16498, 25), (21, NULL), (5114, 64)) AS v (mal_id, episodios)
  JOIN obras o ON o.mal_id = v.mal_id AND o.tipo = 'anime';

INSERT INTO mangas (obra_id, tipo, capitulos)
SELECT o.id, o.tipo, v.capitulos
  FROM (VALUES (2, NULL::int), (121496, 200), (900000001, NULL)) AS v (mal_id, capitulos)
  JOIN obras o ON o.mal_id = v.mal_id AND o.tipo <> 'anime';

INSERT INTO obra_generos (obra_id, genero_id)
SELECT o.id, g.id
  FROM (VALUES (16498, 1), (16498, 8), (21, 1), (21, 2), (5114, 1), (5114, 10),
               (2, 1), (2, 14), (121496, 1), (121496, 10), (900000001, 1), (900000001, 10)) AS v (obra_mal, genero_mal)
  JOIN obras o   ON o.mal_id = v.obra_mal
  JOIN generos g ON g.mal_id = v.genero_mal;

COMMIT;
