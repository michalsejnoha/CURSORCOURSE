/**
 * Vercel: exportuj přímo Express app (ne serverless-http – to je pro Lambda a na Vercelu dává 502).
 * @see https://vercel.com/docs/frameworks/backend/express
 */
const app = require('../app');

module.exports = app;
