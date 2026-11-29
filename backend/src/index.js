const express = require('express');
const { Pool } = require('pg');

const app = express();
const pool = new Pool({ connectionString: process.env.DATABASE_URL });

// Comprueba la conexion con la base de datos
app.get('/api/health', async (req, res) => {
  try {
    const { rows } = await pool.query('SELECT NOW() AS hora');
    res.json({ api: 'ok', database: 'ok', hora: rows[0].hora });
  } catch (err) {
    res.status(500).json({ api: 'ok', database: 'error', detalle: err.message });
  }
});

// PoC: devuelve las obras de la tabla de prueba
app.get('/api/obras', async (req, res) => {
  try {
    const { rows } = await pool.query('SELECT id, titulo, tipo, anio FROM obras ORDER BY titulo');
    res.json(rows);
  } catch (err) {
    res.status(500).json({ error: 'No se pudieron obtener las obras', detalle: err.message });
  }
});

app.listen(process.env.PORT || 3000, () => console.log('Backend escuchando en el puerto 3000'));
