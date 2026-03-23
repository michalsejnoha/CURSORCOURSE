/**
 * Express aplikace (sdílená lokálně i na Vercel serverless).
 * Session přes cookie-session – funguje bez paměti na serveru (vhodné pro Vercel).
 */
const express = require('express');
const cookieSession = require('cookie-session');
const path = require('path');
const fs = require('fs').promises;

const app = express();

const AUTH_USER = process.env.AUTH_USER || 'admin';
const AUTH_PASS = process.env.AUTH_PASS || 'changeme';
const SESSION_SECRET = process.env.SESSION_SECRET || 'zmen-to-v-produkci-min-32-znaku';
const DASHBOARD_FILE = process.env.DASHBOARD_FILE
  ? path.resolve(process.env.DASHBOARD_FILE)
  : path.join(__dirname, 'manager-dashboard-interactive.v3.html');

const isProd = process.env.NODE_ENV === 'production';

app.set('trust proxy', 1);

app.use(express.urlencoded({ extended: true }));
app.use(
  cookieSession({
    name: 'dashsess',
    keys: [SESSION_SECRET],
    maxAge: 24 * 60 * 60 * 1000,
    httpOnly: true,
    sameSite: 'lax',
    secure: isProd,
  })
);

function requireAuth(req, res, next) {
  if (req.session && req.session.user) return next();
  return res.redirect('/login');
}

app.get('/login', (req, res) => {
  if (req.session && req.session.user) return res.redirect('/');
  return res.sendFile(path.join(__dirname, 'login.html'));
});

app.post('/login', (req, res) => {
  const username = (req.body.username || '').trim();
  const password = req.body.password || '';
  if (username === AUTH_USER && password === AUTH_PASS) {
    req.session.user = username;
    return res.redirect('/');
  }
  return res.redirect('/login?error=1');
});

app.post('/logout', (req, res) => {
  req.session = null;
  return res.redirect('/login');
});

const LOGOUT_BAR =
  '<form action="/logout" method="post" style="position:fixed;top:12px;right:12px;z-index:1000;margin:0;">' +
  '<button type="submit" style="padding:8px 14px;border-radius:8px;border:1px solid #e2e8f0;background:#fff;cursor:pointer;font-size:13px;color:#0f172a;">Odhlásit</button>' +
  '</form>';

async function sendDashboardHtml(res) {
  try {
    const html = await fs.readFile(DASHBOARD_FILE, 'utf8');
    const out = html.includes('<div class="wrap">')
      ? html.replace('<div class="wrap">', '<div class="wrap">' + LOGOUT_BAR)
      : html + LOGOUT_BAR;
    res.type('html').send(out);
  } catch (e) {
    res.status(500).send('Nelze načíst dashboard. Zkontroluj cestu DASHBOARD_FILE.');
  }
}

app.get('/', requireAuth, (req, res, next) => {
  sendDashboardHtml(res).catch(next);
});

app.get('/dashboard', requireAuth, (req, res, next) => {
  sendDashboardHtml(res).catch(next);
});

module.exports = app;
