-- =============================================================================
-- Jinkosho - DB/tests_integridad.sql (evidencia de la Sesión 9)
-- Ejecutar DESPUÉS de init.sql sobre una BD limpia:
--   psql -d <bd> -f DB/init.sql
--   psql -d <bd> -f DB/tests_integridad.sql
-- Las líneas marcadas "DEBE FALLAR" muestran un ERROR: es el resultado esperado.
-- Todo se ejecuta dentro de una transacción que termina con ROLLBACK, así que
-- no deja datos en la base de datos.
-- =============================================================================
\set ON_ERROR_STOP off
\set ON_ERROR_ROLLBACK on
BEGIN;

\echo '--- T01 usuario válido'
INSERT INTO usuarios (email, username, password_hash, acepta_privacidad, mayor_14)
VALUES ('Ana@Test.com', 'ana_01', 'hash-demo', true, true);
SELECT id AS uid FROM usuarios WHERE username = 'ana_01' \gset

\echo '--- T02 email repetido con otras mayúsculas (DEBE FALLAR)'
INSERT INTO usuarios (email, username, password_hash, acepta_privacidad, mayor_14)
VALUES ('ana@test.COM', 'otro', 'h', true, true);

\echo '--- T03 sin aceptar la privacidad (DEBE FALLAR)'
INSERT INTO usuarios (email, username, password_hash, acepta_privacidad, mayor_14)
VALUES ('b@test.com', 'bea', 'h', false, true);

\echo '--- T04 username con caracteres no permitidos (DEBE FALLAR)'
INSERT INTO usuarios (email, username, password_hash, acepta_privacidad, mayor_14)
VALUES ('c@test.com', 'a!', 'h', true, true);

\echo '--- T05 mismo mal_id en el mismo "espacio" de MAL (DEBE FALLAR)'
INSERT INTO obras (mal_id, tipo, titulo, estado) VALUES (2, 'manhwa', 'Duplicada', 'finalizado');

\echo '--- T06 mismo mal_id como anime y como manga (DEBE PERMITIRSE)'
INSERT INTO obras (mal_id, tipo, titulo, estado) VALUES (2, 'anime', 'Anime con id 2', 'finalizado');

\echo '--- T07 herencia: fila en animes para una obra que es manga (DEBE FALLAR)'
INSERT INTO animes (obra_id, episodios) SELECT id, 10 FROM obras WHERE mal_id = 2 AND tipo = 'manga';

\echo '--- T08 herencia: tipo "anime" dentro de mangas (DEBE FALLAR)'
INSERT INTO mangas (obra_id, tipo, capitulos) SELECT id, 'anime', 1 FROM obras WHERE titulo = 'Anime con id 2';

\echo '--- T09 progreso por encima del total de episodios (DEBE FALLAR)'
INSERT INTO lista_obras (usuario_id, obra_id, estado, progreso)
SELECT :uid, id, 'en_curso', 26 FROM obras WHERE mal_id = 16498 AND tipo = 'anime';

\echo '--- T10 progreso = total => pasa a completado'
INSERT INTO lista_obras (usuario_id, obra_id, estado, progreso)
SELECT :uid, id, 'en_curso', 25 FROM obras WHERE mal_id = 16498 AND tipo = 'anime';

\echo '--- T11 estado completado => progreso = total'
INSERT INTO lista_obras (usuario_id, obra_id, estado, progreso)
SELECT :uid, id, 'completado', 0 FROM obras WHERE mal_id = 5114 AND tipo = 'anime';
SELECT o.titulo, l.estado, l.progreso
  FROM lista_obras l JOIN obras o ON o.id = l.obra_id ORDER BY o.titulo;

\echo '--- T12 obra en emisión sin total conocido: sin límite superior'
INSERT INTO lista_obras (usuario_id, obra_id, estado, progreso)
SELECT :uid, id, 'en_curso', 1100 FROM obras WHERE mal_id = 21 AND tipo = 'anime';

\echo '--- T13 valoración 11 (DEBE FALLAR) y valoración 8 + media'
INSERT INTO valoraciones (usuario_id, obra_id, puntuacion)
SELECT :uid, id, 11 FROM obras WHERE mal_id = 21 AND tipo = 'anime';
INSERT INTO valoraciones (usuario_id, obra_id, puntuacion)
SELECT :uid, id, 8 FROM obras WHERE mal_id = 21 AND tipo = 'anime';
SELECT titulo, valoracion_media, num_valoraciones FROM v_obras_resumen WHERE mal_id = 21 AND tipo = 'anime';

\echo '--- T14 reseña demasiado corta (DEBE FALLAR)'
INSERT INTO resenas (usuario_id, obra_id, texto)
SELECT :uid, id, 'corta' FROM obras WHERE mal_id = 21 AND tipo = 'anime';

\echo '--- T15 reseña válida y segunda reseña del mismo usuario y obra (DEBE FALLAR)'
INSERT INTO resenas (usuario_id, obra_id, texto)
SELECT :uid, id, repeat('Muy buena obra. ', 5) FROM obras WHERE mal_id = 21 AND tipo = 'anime';
SELECT id AS rid FROM resenas WHERE usuario_id = :uid \gset
INSERT INTO resenas (usuario_id, obra_id, texto)
SELECT :uid, id, repeat('Otra reseña. ', 8) FROM obras WHERE mal_id = 21 AND tipo = 'anime';

\echo '--- T16 comentario vacío (DEBE FALLAR) y comentario válido'
INSERT INTO comentarios (resena_id, usuario_id, texto) VALUES (:rid, :uid, '   ');
INSERT INTO comentarios (resena_id, usuario_id, texto) VALUES (:rid, :uid, 'Estoy de acuerdo');

\echo '--- T17 máximo 10 géneros favoritos: el 11.º (DEBE FALLAR)'
INSERT INTO generos (nombre) SELECT 'extra' || g FROM generate_series(1, 5) g;
INSERT INTO usuario_generos SELECT :uid, id FROM generos ORDER BY id LIMIT 10;
INSERT INTO usuario_generos SELECT :uid, id FROM generos ORDER BY id DESC LIMIT 1;

\echo '--- T18 solo una importación en curso: la segunda (DEBE FALLAR)'
INSERT INTO importaciones (origen) VALUES ('programada');
INSERT INTO importaciones (origen) VALUES ('manual');

\echo '--- T19 búsqueda parcial sin tildes ni mayúsculas'
SELECT titulo FROM obras WHERE lower(f_unaccent(titulo)) LIKE '%shingeki%';

\echo '--- T20 RGPD: al borrar el usuario desaparecen sus datos (todo a 0)'
DELETE FROM usuarios WHERE id = :uid;
SELECT (SELECT count(*) FROM lista_obras)     AS lista,
       (SELECT count(*) FROM valoraciones)    AS valoraciones,
       (SELECT count(*) FROM resenas)         AS resenas,
       (SELECT count(*) FROM comentarios)     AS comentarios,
       (SELECT count(*) FROM usuario_generos) AS generos_fav;

\echo '--- T21 al borrar una obra se borra su fila de subclase'
DELETE FROM obras WHERE mal_id = 16498 AND tipo = 'anime';
SELECT count(*) AS animes_restantes FROM animes;

ROLLBACK;
