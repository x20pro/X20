# X20

X20 — Crypto Recovery & Analysis Machine. A multi-wallet generator (real BIP39,
Bitcoin bech32 + legacy and Ethereum addresses) with an in-browser terminal,
wallet discovery, recovery tools, and an X20 OS login gate.

## X20 OS login

On first launch, X20 shows a private setup screen inside the app where you
choose the administrator username and password (never in chat, never a
default, never hardcoded). After setup, only the X20 OS login screen is
shown until you sign in. Setup is username/password only — there is no
backend/key field on the setup or login screen.

## Supabase configuration

Supabase config comes from Cloudflare environment variables at deploy time:

- `VITE_SUPABASE_URL` — e.g. `https://kdsngkjyzirbzqcsudgt.supabase.co`
- `VITE_SUPABASE_PUBLISHABLE_KEY` — your Supabase Publishable key

X20 reads these from deployment-injected config (`window.__ENV` /
`VITE_SUPABASE_URL` / `VITE_SUPABASE_PUBLISHABLE_KEY`). With no valid env
config it falls back to local setup in the browser.

Never put a Service Role key, `sb_secret_…` key, or any secret key in this
repo or in the frontend. Only Publishable keys (`sb_publishable_…` or a
legacy JWT with role `anon`) are accepted; Service Role / secret keys are
rejected.

## Deploy

Push to `main`, set the two environment variables above in Cloudflare
Pages, and deploy.
