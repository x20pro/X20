#!/usr/bin/env node
/*
 * X20 — Cloudflare Pages env injection.
 *
 * WHY THIS EXISTS: X20 is a single static index.html. Cloudflare Pages env
 * vars (VITE_SUPABASE_URL / VITE_SUPABASE_PUBLISHABLE_KEY) are NOT magically
 * inserted into a static file — with Framework preset "None" and an empty
 * build command, nothing ever read them, so the live page saw NO Publishable
 * key and fell back to local-only auth (the cross-device admin bug).
 *
 * This script is the Cloudflare BUILD COMMAND. At deploy time it reads the
 * two env vars and replaces the <!--__X20_ENV__--> placeholder in index.html
 * with:  <script>window.__ENV = { ... };</script>
 *
 * Publishable key ONLY. A Service Role / secret key (sb_secret_… or a JWT
 * whose role is service_role) makes the build FAIL loudly and is never
 * written into the page. If no key is set, the placeholder is left untouched
 * (the page then runs with window.__ENV = {} and setup stays honestly
 * blocked — it never invents a local admin).
 *
 * Usage (Cloudflare Pages → Settings → Builds & deployments):
 *   Build command:  node scripts/inject-env.js
 * No npm install, no dependencies — plain Node, which Cloudflare provides.
 */
'use strict';

const fs = require('fs');
const path = require('path');

const PLACEHOLDER = '<!--__X20_ENV__-->';
const DEFAULT_URL = 'https://kdsngkjyzirbzqcsudgt.supabase.co';

function jwtRole(key) {
  try {
    const parts = String(key).split('.');
    if (parts.length !== 3) return null;
    let payload = parts[1].replace(/-/g, '+').replace(/_/g, '/');
    while (payload.length % 4) payload += '=';
    const obj = JSON.parse(Buffer.from(payload, 'base64').toString('utf8'));
    return obj && typeof obj.role === 'string' ? obj.role : null;
  } catch (e) { return null; }
}

function isPublishableKey(key) {
  if (!key || typeof key !== 'string') return false;
  const k = key.trim();
  if (!k) return false;
  if (/service_role/i.test(k)) return false;
  if (k.indexOf('sb_secret_') === 0) return false;
  if (k.indexOf('sb_publishable_') === 0) return k.length > 'sb_publishable_'.length;
  return jwtRole(k) === 'anon';
}

function fail(msg) {
  console.error('[inject-env] ERROR: ' + msg);
  process.exit(1);
}

function main() {
  const target = process.argv[2]
    ? path.resolve(process.argv[2])
    : (fs.existsSync(path.resolve('index.html'))
        ? path.resolve('index.html')
        : path.resolve(__dirname, '..', 'index.html'));

  const url = (process.env.VITE_SUPABASE_URL || '').trim().replace(/\/$/, '');
  const key = (process.env.VITE_SUPABASE_PUBLISHABLE_KEY || '').trim();

  if (!key) {
    console.warn('[inject-env] VITE_SUPABASE_PUBLISHABLE_KEY is not set — leaving ' +
      path.basename(target) + ' untouched. The deployed page will have no server ' +
      'config and first-time setup will stay blocked (by design). Set the env var ' +
      'in Cloudflare Pages → Settings → Environment variables and redeploy.');
    return;
  }

  if (key.indexOf('sb_secret_') === 0 || /service_role/i.test(key) || jwtRole(key) === 'service_role') {
    fail('VITE_SUPABASE_PUBLISHABLE_KEY contains a SECRET / Service Role key. ' +
      'Refusing to write it into a public web page. Put the Publishable key ' +
      '(sb_publishable_…) in that variable instead.');
  }
  if (!isPublishableKey(key)) {
    fail('VITE_SUPABASE_PUBLISHABLE_KEY is not a recognised Publishable key ' +
      '(expected sb_publishable_… or a JWT with role "anon"). Nothing was written.');
  }

  const finalUrl = url || DEFAULT_URL;
  if (!/^https:\/\/[a-z0-9-]+\.supabase\.co$/i.test(finalUrl)) {
    fail('VITE_SUPABASE_URL is not a valid Supabase project URL: ' + finalUrl);
  }

  let html;
  try { html = fs.readFileSync(target, 'utf8'); }
  catch (e) { fail('cannot read ' + target + ': ' + e.message); }

  const envJson = JSON.stringify({
    VITE_SUPABASE_URL: finalUrl,
    VITE_SUPABASE_PUBLISHABLE_KEY: key
  }).replace(/<\//g, '<\\/');
  const snippet = '<script>window.__ENV = ' + envJson + ';</script>';

  if (html.indexOf(PLACEHOLDER) !== -1) {
    html = html.replace(PLACEHOLDER, snippet);
  } else if (/<script>window\.__ENV = \{[^<]*\};<\/script>/.test(html)) {
    /* Re-running on an already-injected copy (e.g. local test): replace it. */
    html = html.replace(/<script>window\.__ENV = \{[^<]*\};<\/script>/, snippet);
  } else {
    fail('placeholder ' + PLACEHOLDER + ' not found in ' + target +
      ' and no previously injected window.__ENV script exists. Nothing was written.');
  }

  fs.writeFileSync(target, html);
  console.log('[inject-env] OK: window.__ENV written into ' + path.basename(target) +
    ' (url: ' + finalUrl + ', Publishable key: present, ' + key.length + ' chars, value not logged).');
}

main();
