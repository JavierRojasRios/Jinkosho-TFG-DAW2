# Arquitectura del sistema y Prueba de Concepto (PoC): Jinkosho

| Dato | Valor |
|---|---|
| Proyecto | Jinkosho: tracker y recomendador de anime y manga |
| Equipo | Javier Rojas Ríos y Rafael Guerrero Martín |
| Repositorio | [https://github.com/JavierRojasRios/Jinkosho-TFG-DAW2](https://github.com/JavierRojasRios/Jinkosho-TFG-DAW2) |
| Módulo | Proyecto Intermodular (2.º DAW) |
| Fecha | 29/11/2026 |

---

## 1. Visión general de la arquitectura

Jinkosho sigue un modelo **desacoplado de 4 capas**. Cada capa solo se comunica con la contigua, de modo que el frontend nunca accede a la base de datos y los usuarios nunca dependen directamente de la API de MyAnimeList (MAL).

| Capa | Tecnología | Responsabilidad |
|---|---|---|
| **1. Presentación** | React + Vite, renderizado en el cliente (**SPA**) | Pantallas del catálogo, ficha, lista personal y reseñas. Pide datos a la API y los muestra. |
| **2. Lógica de negocio** | Node.js + Express, **API REST** con JSON | Valida las peticiones, aplica las reglas de negocio de la ERS, gestiona la autenticación con **sesiones en el servidor** (`express-session`, guardadas en PostgreSQL) y una cookie de sesión `HttpOnly`, y lanza la importación de MAL. |
| **3. Persistencia** | PostgreSQL 17, accedido con el driver `pg` y SQL parametrizado | Guarda usuarios, obras, géneros, listas, valoraciones y reseñas. Los cambios de esquema se versionan como scripts SQL numerados en `database/`. La API de MAL es una fuente externa que solo usa el importador. |
| **4. Infraestructura** | Docker + Docker Compose, en local | Un contenedor por servicio, red interna de Docker y volumen persistente para los datos. |

**Flujo de una petición típica** (por ejemplo, ver el catálogo):

1. El usuario abre la SPA en el navegador (`http://localhost:5173`).
2. React hace `fetch('/api/obras')`. El servidor del frontend reenvía `/api` al backend (`http://backend:3000`) por la red interna de Docker, así que el navegador solo habla con un origen y no hay CORS.
3. Express recibe la petición, pasa por los middlewares (seguridad, autenticación, validación) y llama al servicio y al repositorio correspondientes.
4. El repositorio consulta PostgreSQL (`database:5432`) y devuelve las filas.
5. La API responde en JSON y React pinta la tabla.

El catálogo se llena con un **proceso de importación** del backend que consulta la API de MAL por HTTPS y guarda las obras en PostgreSQL (RF-08). Las peticiones de los usuarios siempre se sirven desde la base de datos local (RNF-09).

---

## 2. Diagrama de arquitectura

```mermaid
flowchart TB
    U(["Usuario<br/>navegador"])

    subgraph C4["Capa 4 · Infraestructura: Docker Compose (red interna jinkosho-tfg-daw2_default)"]
        direction TB
        subgraph C1["Capa 1 · Presentación"]
            FE["<b>frontend</b><br/>React + Vite (SPA)<br/>contenedor jinkosho_frontend<br/>puerto 5173"]
        end
        subgraph C2["Capa 2 · Lógica de negocio"]
            BE["<b>backend</b><br/>Node.js + Express (API REST)<br/>Middlewares → Controladores →<br/>Servicios → Repositorios<br/>contenedor jinkosho_backend<br/>puerto 3000"]
        end
        subgraph C3["Capa 3 · Persistencia"]
            DB[("<b>database</b><br/>PostgreSQL 17<br/>contenedor jinkosho_db<br/>puerto 5432")]
            VOL[["volumen<br/>postgres_data"]]
        end
    end

    MAL["API de MyAnimeList<br/>(externa)"]

    U -- "HTTP :5173<br/>HTML/JS" --> FE
    FE -- "HTTP /api → backend:3000<br/>REST + JSON<br/>cookie de sesión" --> BE
    BE -- "SQL parametrizado<br/>(TCP :5432, driver pg)" --> DB
    DB --- VOL
    BE -. "HTTPS + JSON<br/>solo el importador" .-> MAL
```

**Puertos y protocolos**

| Origen → destino | Protocolo | Puerto | Formato |
|---|---|---|---|
| Navegador → frontend | HTTP | 5173 (publicado en el equipo) | HTML, JS, CSS |
| Frontend → backend | HTTP (proxy `/api`) | 3000 (red interna, también publicado para pruebas) | REST + JSON; cookie de sesión |
| Backend → base de datos | Protocolo de PostgreSQL sobre TCP | 5432 (red interna, también publicado para clientes SQL) | SQL |
| Backend → MAL | HTTPS | 443 | JSON (solo el proceso de importación) |

Los servicios se encuentran por su **nombre en Compose** (`backend`, `database`), sin IPs fijas. Las credenciales llegan a los contenedores como variables de entorno desde el archivo `.env`, que no se sube al repositorio.

---

## 3. Patrones de diseño aplicados

| Patrón | Capa | Problema concreto de Jinkosho que resuelve |
|---|---|---|
| **Middleware** | Backend | Hay comprobaciones comunes a muchas rutas: comprobar que hay una sesión iniciada en las rutas privadas (RNF-03), validar entradas (por ejemplo, la puntuación de 1 a 10 en RF-11), limitar los intentos de login (RF-02) y devolver los errores en un formato único. Cada una es un middleware de Express que se encadena en las rutas que lo necesitan, en vez de repetir código en cada controlador. |
| **Repository** | Backend | Toda la lógica de acceso a datos (obras, listas, reseñas) se aísla en repositorios (`obrasRepository`, `listasRepository`...). Las consultas SQL (siempre parametrizadas con `$1`, `$2`...) solo están en los repositorios: los servicios no escriben SQL, se pueden probar con repositorios simulados y, si cambia una tabla, solo se toca su repositorio. |
| **Adapter** | Backend | La API de MAL es externa y puede cambiar o caerse (riesgo RT-01). Un adaptador `services/malClient` traduce sus respuestas al modelo interno de `Obra`. Si MAL cambia su formato, o hay que cambiar a otra fuente como AniList, solo se toca el adaptador. |
| **DTO** (Data Transfer Object) | Backend | La API nunca devuelve las filas de la base de datos tal cual. Se construyen objetos de respuesta con solo los campos necesarios: por ejemplo, el usuario se devuelve sin el hash de la contraseña (RF-01) y la ficha de una obra combina obra, géneros y media de valoraciones (RF-07). |
| **Componente / Contenedor** | Frontend | Los componentes de presentación (`ObraCard`, `TablaObras`, `Estrellas`) solo reciben datos por *props* y se reutilizan en el catálogo, las recomendaciones y la lista personal. Los componentes contenedor (`CatalogoPage`, `MiListaPage`) piden los datos a la API y gestionan la carga y los errores. |

---

## 4. Estrategia de rendimiento y escalabilidad

| Capa | Medida | Cómo se aplica | Requisito |
|---|---|---|---|
| Base de datos | **Índices** | `UNIQUE` en `obras.mal_id` (evita duplicados en la importación y acelera el *upsert*); índice de trigramas (`pg_trgm`) sobre el título para la búsqueda parcial; índices en las claves ajenas de `listas`, `valoraciones` y `resenas`. | RF-06, RF-08, RNF-01 |
| API | **Paginación obligatoria** | Los listados aceptan `pagina` y `tamano` (24 por defecto, 60 como máximo), así nunca se devuelve el catálogo entero. | RF-05, RNF-01 |
| API | **Caché en memoria** | El ranking de populares se calcula como mucho una vez por hora y se guarda en memoria. | RF-10 |
| API | **Sesiones en la base de datos** | Las sesiones se guardan en PostgreSQL y no en la memoria del proceso, así que se puede reiniciar el backend o levantar varias réplicas sin que los usuarios pierdan la sesión. | RNF-03 |
| API | **Importación fuera de las peticiones** | La sincronización con MAL es un proceso programado (de madrugada) con límite de peticiones; los usuarios nunca esperan a MAL. | RF-08, RNF-09 |
| Frontend | ***Lazy loading*** | Cada página se carga con `React.lazy` solo cuando se visita, y las portadas usan `loading="lazy"`. Objetivo: paquete inicial de 250 KB o menos (gzip). | RNF-02 |
| Frontend | **Caché de peticiones** | Las respuestas de la API se guardan en el cliente para no repetir la misma petición al volver a una pantalla. | RNF-02 |

---

## 5. Validación mediante Prueba de Concepto (PoC)

La PoC es un ***walking skeleton***: un flujo vertical mínimo que atraviesa las cuatro capas con datos reales de la base de datos.

| Capa | Qué hace en la PoC | Archivo |
|---|---|---|
| Persistencia | Crea la tabla `obras` y la rellena con 6 obras de prueba (anime, manga, manhwa y manhua) al crear la base de datos | `database/init/01_poc.sql` |
| Lógica de negocio | `GET /api/obras` consulta la tabla y devuelve las obras en JSON. `GET /api/health` comprueba la conexión con la BD. | `backend/src/index.js` |
| Presentación | Pantalla que llama a `/api/obras` y muestra las obras en una tabla | `frontend/src/App.jsx` |
| Infraestructura | Tres contenedores conectados por la red de Docker | `docker-compose.yml` |

### 5.1 Estructura de carpetas

```
Jinkosho-TFG-DAW2/
├── docker-compose.yml          # database + backend + frontend
├── .env.example                # variables de entorno (sin valores reales)
├── .gitignore
├── README.md
├── DOCS/
│   ├── ARCHITECTURE.md         # este documento
│   ├── ERS.md
│   ├── ESTIMATION_GANTT.md
│   ├── RISK_MANAGEMENT.md
│   └── img/                    # capturas de la PoC
├── database/
│   └── init/01_poc.sql         # tabla y datos de prueba
├── backend/
│   ├── Dockerfile
│   ├── package.json
│   └── src/index.js            # API Express: /api/health y /api/obras
└── frontend/
    ├── Dockerfile
    ├── package.json
    ├── vite.config.js          # proxy /api -> backend:3000
    ├── index.html
    └── src/
        ├── main.jsx
        └── App.jsx             # pantalla que consume /api/obras
```

### 5.2 Instrucciones de arranque

```bash
git clone https://github.com/JavierRojasRios/Jinkosho-TFG-DAW2.git
cd Jinkosho-TFG-DAW2
cp .env.example .env              # Windows (cmd): copy .env.example .env
docker compose up --build -d
docker compose ps                 # jinkosho_db, jinkosho_backend y jinkosho_frontend en "Up"
```

Después:

- **Frontend:** http://localhost:5173 muestra la tabla con las 6 obras.
- **API:** http://localhost:3000/api/obras devuelve las mismas obras en JSON.

> **Importante:** PostgreSQL solo ejecuta `database/init/01_poc.sql` la primera vez que crea el volumen de datos. Si ya habías levantado el entorno de la Sesión 4, borra antes el volumen con `docker compose down -v`.

### 5.3 Evidencias de funcionamiento

**Contenedores en ejecución** (`docker compose ps`):

![Contenedores de la PoC en ejecución](img/poc-docker-ps.png)

**Comunicación de extremo a extremo** (navegador en `http://localhost:5173`, datos leídos de PostgreSQL a través de la API):

![Pantalla de la PoC en el navegador](img/poc-navegador.png)

---

## 6. Stack tecnológico

Lista completa de tecnologías del proyecto. ✅ = ya en uso en el repositorio; 🔜 = se incorporará al desarrollar la funcionalidad indicada. Todas las librerías de JavaScript se instalan desde npm.

| Capa | Tecnología | Para qué se usa | Estado |
|---|---|---|---|
| Frontend | React | Interfaz de usuario basada en componentes (SPA) | ✅ |
| Frontend | Vite | Servidor de desarrollo, proxy `/api` al backend y compilación | ✅ |
| Frontend | React Router | Rutas de la SPA (`/catalogo`, `/obra/:id`, `/mi-lista`...) | 🔜 |
| Frontend | TanStack Query | Caché de las peticiones a la API | 🔜 |
| Frontend | Tailwind CSS | Estilos y diseño responsive | 🔜 |
| Backend | Node.js | Entorno de ejecución del servidor | ✅ |
| Backend | Express | API REST (rutas, middlewares, JSON) | ✅ |
| Backend | `pg` | Driver de PostgreSQL; todas las consultas SQL son parametrizadas | ✅ |
| Backend | `express-session` + `connect-pg-simple` | Sesiones de usuario guardadas en PostgreSQL (RF-02, RF-03) | 🔜 |
| Backend | bcrypt | Hash de contraseñas (RF-01, RNF-03) | 🔜 |
| Backend | Zod | Validación de los datos de entrada | 🔜 |
| Backend | helmet, express-rate-limit | Cabeceras de seguridad y límite de intentos de login (RNF-04, RF-02) | 🔜 |
| Backend | node-cron | Importación programada desde MyAnimeList (RF-08) | 🔜 |
| Persistencia | PostgreSQL 17 | Base de datos relacional; extensiones `pg_trgm` y `unaccent` para la búsqueda (RF-06) | ✅ |
| Fuente externa | API de MyAnimeList (v2) | Origen del catálogo; Jikan como fuente alternativa | 🔜 |
| Infraestructura | Docker, Docker Compose | Contenedores de frontend, backend y base de datos | ✅ |
| Pruebas | Vitest + Supertest | Tests unitarios y de integración del backend | 🔜 |
| Pruebas | Vitest + React Testing Library | Tests de componentes del frontend | 🔜 |
| Pruebas | Playwright | Tests E2E en Chromium, Firefox y WebKit (RNF-10) | 🔜 |
| Pruebas | autocannon o k6 | Pruebas de carga (RNF-01) | 🔜 |
| Calidad | ESLint, GitHub Actions | Análisis de código y ejecución de lint y tests en cada Pull Request (RNF-08) | 🔜 |
| Gestión | Git, GitHub, GitHub Projects | Control de versiones, ramas `feat/...` y tablero Kanban | ✅ |
