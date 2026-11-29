import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Las peticiones a /api se reenvian al backend, asi el navegador no hace peticiones
// a otro origen y no hay errores de CORS.
export default defineConfig({
  plugins: [react()],
  server: {
    host: '0.0.0.0',
    port: 5173,
    proxy: {
      '/api': process.env.API_URL || 'http://localhost:3000'
    }
  }
});
