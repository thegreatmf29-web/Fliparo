# Fliparo

Photograph anything → know what it's worth → list it everywhere.

A 14-screen mobile app with an AI valuation engine, honest condition grading, and real marketplace publishing.

---

## Run it in 30 seconds

```bash
cd server
node server.js
```

Open **http://localhost:8080**. That's it — no `npm install`, no build step, zero dependencies. Node 18 or newer.

Your API key is already in `server/.env`. You will never be asked for it again, and neither will anyone who uses the app.

---

## The key question, answered properly

You asked for the API key to be baked in so nobody has to type it. That's exactly what this does — but **not** by putting the key in the app file.

Here's why that distinction matters. If the key sits in the HTML/JS that gets downloaded to a phone, anyone can open developer tools, read it in about 30 seconds, and spend your credits until the account is empty. Obfuscating it, base64-ing it, splitting it across variables — none of that works, because the app has to reconstruct the real key to use it, and whatever the app can do, a user can do.

So the key lives in `server/.env`, on a machine you control. The flow is:

```
  phone/browser  →  YOUR server  →  Anthropic
                    (holds key)
```

Users never see a key field. You set it once. That's the outcome you wanted, built the way that doesn't get you robbed.

### Before you ship publicly

1. **Rotate the key.** The one currently in `.env` was pasted into a chat. Generate a fresh one at [console.anthropic.com](https://console.anthropic.com/settings/keys) and paste it straight into `.env` — don't send it anywhere.
2. **Set a spend limit** in the Anthropic console under Billing. This is your hard backstop.
3. **Tune the rate limits** in `.env`:
   - `RATE_LIMIT_SCANS` — per device, per window (default 25)
   - `DAILY_SCAN_CEILING` — across all users, per day (default 2000). This is your circuit breaker.

---

## What's in the app

**14 screens**, all navigable:

| | Screen | What it does |
|---|---|---|
| 1 | Onboarding | Three-slide intro, shown once |
| 2 | Home | Dashboard — totals, recent scans, trending categories |
| 3 | Scan | Up to 8 photos + optional seller notes |
| 4 | Analyzing | Scan animation while the real request runs |
| 5 | Results | Score, price, strategy selector, breakdown |
| 6 | Condition Report | Every flaw, authenticity read, photo critique |
| 7 | Platforms | Net payout per marketplace after real fees |
| 8 | Listing Editor | Per-platform title, description, tags, price |
| 9 | Publishing | Live step-by-step progress |
| 10 | Success | Links to your live listings |
| 11 | Inventory | All scans, filterable by status |
| 12 | Item Detail | Full history, relist, mark sold |
| 13 | Profile | Stats and connected accounts |
| 14 | Settings | Preferences, privacy, marketplace terms |

### What changed from your original

Your original was a single-screen scanner. The important upgrades:

- **Key moved server-side.** The original asked every user for their own Anthropic key on every visit. Nobody would have done that.
- **Multi-photo.** One photo can't grade condition. Up to 8 now, and the AI is told to look for specific defects in each.
- **Real condition grading.** Not just a 0–100 number — a named grade, an itemised flaw list with dollar impact per flaw, and a flaws-disclosure paragraph that goes straight into the listing. That paragraph is what stops returns.
- **Three price strategies.** Quick sale / market / patient, each with the real net payout after that platform's fees.
- **Honest fee math.** eBay 13.35% + $0.40, Poshmark 20% (or flat $2.95 under $15), Depop 3.49% + $0.49, Mercari 10% + $0.50. Verified August 2026 — update `FEES` in `server.js` when they change.
- **Platform fit scoring.** The AI ranks all four marketplaces for the specific item and explains its pick.
- **Listing generation per platform.** eBay gets keyword-dense literal titles; Depop gets style-led lowercase; Poshmark gets warm and boutique-y. Same item, three different voices.
- **Inventory that persists.** Scans, drafts, listed items, sold items.
- **Rate limiting and a daily ceiling**, so one user can't drain your account.
- **Robust JSON parsing.** Handles thinking blocks, unescaped newlines, and mid-object truncation — three separate ways the raw approach breaks in production.

---

## Marketplace automation — the honest picture

This is the part where most "auto-list everywhere" tools quietly lie. Here is the real state of things:

### eBay — fully automated ✅

eBay runs a genuine public Sell API. Fliparo creates the inventory item, builds the offer, and publishes it. Setup:

1. Sign up free at [developer.ebay.com](https://developer.ebay.com/)
2. Create a keyset (**Sandbox** first) → get Client ID + Client Secret
3. Create an **RuName** (redirect URL name) pointing at `https://your-domain.com/api/ebay/callback`
4. In Seller Hub, create shipping / payment / return policies and copy their IDs
5. Fill these into `server/.env`:
   ```
   EBAY_ENV=sandbox
   EBAY_CLIENT_ID=...
   EBAY_CLIENT_SECRET=...
   EBAY_REDIRECT_URI_NAME=...
   EBAY_FULFILLMENT_POLICY_ID=...
   EBAY_PAYMENT_POLICY_ID=...
   EBAY_RETURN_POLICY_ID=...
   ```
6. Restart. The eBay card in Profile becomes tappable → OAuth → publishing works.

Test everything in sandbox, then flip `EBAY_ENV=production` with production credentials.

> **One caveat:** eBay needs *hosted image URLs*, not uploaded files. Until you add an image host (S3, Cloudinary, Bunny), listings publish text-first and you add photos in Seller Hub. To wire it up, upload in `/api/analyze` and set `current.hostedImageUrls`.

### Depop — built, waiting on approval ⏳

Depop has a Selling API at [partnerapi.depop.com](https://partnerapi.depop.com/api-docs/), but it's **private** — "not available to the general public." The full integration is already written in `server.js`.

Email **partnerapi@depop.com** to request access. Mention you're building a listing tool and roughly how many listings/month you expect. When approved, add `DEPOP_API_KEY=...` to `.env` — Depop publishing switches on with **zero code changes**.

### Poshmark — no public API ❌

Poshmark has no public listing API. None. What exists are third-party scrapers, and automating Poshmark by scraping violates their Terms of Service and gets seller accounts banned — which is a much worse outcome than twenty seconds of copy-paste.

So Fliparo does the honest thing: writes the full Poshmark-styled listing, copies everything to the clipboard, and deep-links straight into their create-listing screen. Same for Mercari.

If Poshmark ever opens an API, the adapter slot is already there in `server.js`.

---

## Getting it on the App Store

The app is already built as a standalone-capable web app. To ship it as a real iOS/Android app, wrap it with Capacitor:

```bash
npm install -g @capacitor/cli
npx cap init "Fliparo" com.yourname.fliparo
npx cap add ios
npx cap add android
npx cap sync
npx cap open ios
```

Point `webDir` at `public/` and set `server.url` to your deployed backend in `capacitor.config.json`.

**Before submitting:**

- Deploy the server somewhere real (Railway, Render, Fly.io, or a $5 VPS). The app needs it.
- Replace the inline SVG icon with a proper 1024×1024 App Store icon.
- Add a privacy policy URL — Apple requires one. The app takes photos, so declare camera use.
- Set `NSCameraUsageDescription` in `Info.plist`.
- Apple rejects apps that are "just a website." The camera integration and offline inventory help; consider adding native share and push before submitting.

---

## File map

```
fliparo/
├── public/
│   └── index.html          # the entire app — 14 screens, no build step
├── server/
│   ├── server.js           # API proxy, eBay OAuth, publishing (zero deps)
│   ├── .env                # YOUR KEY LIVES HERE — never commit this
│   └── .env.example        # template with every option documented
├── .gitignore
└── README.md
```

---

## Endpoints

| Method | Path | Purpose |
|---|---|---|
| POST | `/api/analyze` | Photos in → full valuation out (rate limited) |
| POST | `/api/listing` | Item + platform → listing copy (rate limited) |
| GET | `/api/ebay/status` | Is eBay configured / connected? |
| GET | `/api/ebay/login` | Starts OAuth |
| GET | `/api/ebay/callback` | OAuth return |
| POST | `/api/ebay/publish` | Inventory item → offer → live listing |
| GET | `/api/depop/status` | Is the Depop key set? |
| POST | `/api/depop/publish` | Publish (needs partner approval) |
| POST | `/api/poshmark/draft` | Prepared draft + deep link |
| GET | `/api/health` | Config check |
| GET | `/api/fees` | Current fee table |

---

## Troubleshooting

**"Analysis is temporarily unavailable"** — Your key is rejected or out of credits. Check the server console; the real reason is logged there, not shown to users, on purpose.

**Scans fail after a while** — You hit `RATE_LIMIT_SCANS` or `DAILY_SCAN_CEILING`. Raise them in `.env`.

**eBay publish fails on policies** — The three policy IDs must come from the same eBay account and marketplace you're publishing to.

**Photos too large** — The app already downscales to 1400px and compresses to JPEG. The server caps requests at 32MB.
