/**
 * Vercel serverless handler pro celou Express aplikaci.
 */
const serverless = require('serverless-http');
const app = require('../app');

module.exports = serverless(app);
