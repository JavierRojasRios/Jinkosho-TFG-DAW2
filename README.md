# Jinkosho-TFG-DAW2

Jinkosho is an anime and manga tracker where you can submit your favourite anime/manga, get a recommendation, submit a review or track your progress of your anime and manga. It has a database where we download the information from MAL to be up to date on the recent anime and mangas. Mangas divide in 3 types, manhwa manhua and manga.

## Entorno de desarrollo local

Requisitos: Git y Docker Desktop (o Docker Engine con Compose).

1. Clonar el repositorio:
   ```bash
   git clone https://github.com/JavierRojasRios/Jinkosho-TFG-DAW2.git
   cd Jinkosho-TFG-DAW2
   ```
2. Crear el archivo `.env` a partir de la plantilla y cambiar la contraseña:
   ```bash
   cp .env.example .env        # Windows (cmd): copy .env.example .env
   ```
3. Levantar los contenedores:
   ```bash
   docker compose up -d --build
   ```
4. Comprobar que los dos contenedores (`jinkosho_db` y `jinkosho_backend`) están en estado `Up`:
   ```bash
   docker compose ps
   ```
5. Comprobar la conexión entre el backend y la base de datos abriendo http://localhost:3000/api/health en el navegador. Debe responder `"database":"ok"`.

Para parar el entorno: `docker compose down` (añade `-v` para borrar también los datos de la base de datos).
