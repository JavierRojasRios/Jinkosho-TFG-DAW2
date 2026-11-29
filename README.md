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
4. Comprobar que los tres contenedores (`jinkosho_db`, `jinkosho_backend` y `jinkosho_frontend`) están en estado `Up`:
   ```bash
   docker compose ps
   ```
5. Abrir http://localhost:5173 en el navegador: la página muestra las obras de prueba leídas de la base de datos a través de la API.

Más detalles en [DOCS/ARCHITECTURE.md](DOCS/ARCHITECTURE.md).

Para parar el entorno: `docker compose down` (añade `-v` para borrar también los datos de la base de datos).
