/**
 * Lokální spuštění: node server.js
 * Na Vercel se používá api/index.js (viz vercel.json).
 */
const app = require('./app');

const PORT = Number(process.env.PORT) || 3000;

if (require.main === module) {
  app.listen(PORT, () => {
    // eslint-disable-next-line no-console
    console.log(`Dashboard auth server: http://localhost:${PORT}`);
  });
}
