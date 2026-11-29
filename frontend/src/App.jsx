import { useEffect, useState } from 'react';

// PoC: pide las obras al backend (que las lee de PostgreSQL) y las muestra
export default function App() {
  const [obras, setObras] = useState([]);
  const [error, setError] = useState(null);

  useEffect(() => {
    fetch('/api/obras')
      .then((res) => {
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        return res.json();
      })
      .then(setObras)
      .catch((err) => setError(err.message));
  }, []);

  return (
    <main style={{ fontFamily: 'sans-serif', maxWidth: 640, margin: '40px auto' }}>
      <h1>Jinkosho</h1>
      <p>Prueba de concepto: datos leídos de PostgreSQL a través de la API.</p>
      {error && <p style={{ color: 'red' }}>Error al cargar las obras: {error}</p>}
      <table border="1" cellPadding="6" style={{ borderCollapse: 'collapse', width: '100%' }}>
        <thead>
          <tr><th>ID</th><th>Título</th><th>Tipo</th><th>Año</th></tr>
        </thead>
        <tbody>
          {obras.map((o) => (
            <tr key={o.id}><td>{o.id}</td><td>{o.titulo}</td><td>{o.tipo}</td><td>{o.anio}</td></tr>
          ))}
        </tbody>
      </table>
    </main>
  );
}
