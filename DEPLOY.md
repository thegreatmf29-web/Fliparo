# Putting Fliparo on the internet, for free

**Recommended: Render free tier.** No credit card, 750 instance-hours a month, and it runs a real always-on Node process — which this app needs, because the analysis request takes 10–30 seconds and most "free" serverless tiers cut you off before that.

Total time: about 10 minutes.

---

## Step 1 — Get the code on GitHub

```bash
cd fliparo
git init
git add .
git commit -m "Fliparo"
```

**Before you push, check that your key is not in the commit:**

```bash
git ls-files | grep -i env
```

This should print `server/.env.example` and **not** `server/.env`. The `.gitignore` already handles it, but check anyway — a key pushed to GitHub gets found by scrapers within minutes.

Then create an empty repo on github.com and:

```bash
git remote add origin https://github.com/YOURNAME/fliparo.git
git branch -M main
git push -u origin main
```

Make it **private** unless you have a reason not to.

---

## Step 2 — Deploy on Render

1. Sign up at [render.com](https://render.com) with your GitHub account (no card needed)
2. **New → Blueprint**
3. Pick your `fliparo` repo — it reads `render.yaml` automatically
4. It'll ask for `ANTHROPIC_API_KEY`. Paste your key. **This is the only place it goes.**
5. **Apply**

Two or three minutes later you'll have a live URL like `https://fliparo.onrender.com`.

Open it on your phone. It works.

### If you'd rather not use the blueprint

**New → Web Service**, connect the repo, then:

| Field | Value |
|---|---|
| Runtime | Node |
| Build command | *(leave blank)* |
| Start command | `node server/server.js` |
| Instance type | Free |
| Health check path | `/api/health` |

Then add `ANTHROPIC_API_KEY` under **Environment**.

---

## Step 3 — Deal with the sleep problem

Free instances **spin down after 15 minutes of inactivity**, and the next request takes 30–60 seconds to wake them. For an app where someone taps "Analyze" and waits, that's a bad first impression.

Fix it with a free uptime pinger:

1. Go to [cron-job.org](https://cron-job.org) (free, no card)
2. Create a job hitting `https://your-app.onrender.com/api/health`
3. Every **10 minutes**

The math works out: 24/7 uptime is ~744 hours a month, and Render gives you 750. One service, always awake, still free — but you can only run *one* free service this way, so don't deploy a second.

---

## Step 4 — Add it to your home screen

On your phone, open the URL → Share → **Add to Home Screen**.

It launches fullscreen with no browser chrome, its own icon, and its own app switcher entry. The manifest and iOS meta tags are already in place. For most purposes this is indistinguishable from an App Store app — and it costs nothing, needs no developer account, and updates instantly when you push.

If you later want it *actually* in the App Store, see the Capacitor section in the README. That path costs $99/year for an Apple Developer account.

---

## Step 5 — If you're connecting eBay

Once you have your real URL, update two things:

1. In `render.yaml` or the Render dashboard, set `PUBLIC_URL=https://your-app.onrender.com`
2. In your eBay developer account, set the RuName redirect to `https://your-app.onrender.com/api/ebay/callback`

eBay requires HTTPS for OAuth redirects. Render gives you HTTPS free, so this just works — it wouldn't from `localhost`.

**One caveat:** eBay sessions are stored on disk at `/tmp`, which Render wipes on every deploy. Users will occasionally need to reconnect eBay. Fixing that properly means a real database — Render's free Postgres works, but it expires after 30 days on the free plan.

---

## Cost control — read this before sharing the link

Every scan costs you real money. Once the URL is public, anyone who finds it spends your credits.

The defaults in `render.yaml` are deliberately tight:

- `RATE_LIMIT_SCANS=10` per device per hour
- `DAILY_SCAN_CEILING=300` across everyone, per day

Do these two things as well:

1. **Set a hard spend limit** in the [Anthropic console](https://console.anthropic.com) under Billing. This is the only backstop that can't be bypassed.
2. **Don't post the link publicly** until you've watched the cost for a few days with real usage.

If you want to keep it genuinely private, the simplest approach is an access code — add a check in `gate()` that requires a shared secret in the request header, and put that secret in the app. It won't stop a determined person, but it stops search engines and casual passers-by, which is 99% of the risk.

---

## Other free options, briefly

| Platform | Verdict |
|---|---|
| **Render** | Recommended. Real free tier, no card, handles long requests. |
| **Koyeb** | Also works. 1 free service, 256MB RAM, no card. Slightly tighter on memory. |
| **Cloudflare Workers** | 100k requests/day free, never sleeps — but you'd have to rewrite the server for the Workers runtime, and the free CPU limit is awkward. |
| **Vercel / Netlify** | Built for static sites and short functions. Your analysis requests are too long. |
| **Railway** | Only $1/month of credit now. Runs out in days. |
| **Fly.io** | Free tier is gone. |

---

## Troubleshooting

**Blank page** — Check Render logs. Usually the start command; it must be `node server/server.js` from the repo root.

**"Analysis is temporarily unavailable"** — `ANTHROPIC_API_KEY` isn't set in Render's Environment tab, or it's wrong. `/api/health` tells you: `keyConfigured` should be `true`.

**First load takes a minute** — That's the spin-down. Set up the cron ping in Step 3.

**Works on desktop, not phone** — Camera access requires HTTPS. Render provides it; make sure you're on `https://`, not `http://`.
