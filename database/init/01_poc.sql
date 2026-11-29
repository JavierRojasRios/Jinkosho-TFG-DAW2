-- Prueba de Concepto: tabla de obras con datos de prueba.
-- PostgreSQL ejecuta este script solo la primera vez que se crea el volumen de datos.
CREATE TABLE IF NOT EXISTS obras (
    id     SERIAL PRIMARY KEY,
    titulo VARCHAR(200) NOT NULL,
    tipo   VARCHAR(10)  NOT NULL CHECK (tipo IN ('anime', 'manga', 'manhwa', 'manhua')),
    anio   INTEGER
);

INSERT INTO obras (titulo, tipo, anio) VALUES
    ('Shingeki no Kyojin', 'anime', 2013),
    ('One Piece', 'anime', 1999),
    ('Fullmetal Alchemist: Brotherhood', 'anime', 2009),
    ('Berserk', 'manga', 1989),
    ('Solo Leveling', 'manhwa', 2018),
    ('Tales of Demons and Gods', 'manhua', 2015);
