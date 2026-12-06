# Mindrop TMDB proxy

A Cloudflare Worker between Mindrop and TMDB. The app's film and TV lookups go through it,
so the TMDB API token stays on Cloudflare as a secret and never ships inside the app.

It forwards only what `TMDBClient` sends, and refuses everything else:

| Route | Parameters |
|---|---|
| `GET /search/movie`, `GET /search/tv` | `query` (required, up to 200 characters), `include_adult=false`, `primary_release_year`, `first_air_date_year`, `language` |
| `GET /find/tt…` (an IMDb ID) | `external_source=imdb_id` (required), `language` |
| `GET /movie/{id}`, `GET /tv/{id}` | `append_to_response` (from `images`, `credits`, `videos`), `include_image_language`, `language` |

The app appends these paths to the proxy's address, so the Worker serves them at the root,
not under `/3`.

- **Token**: the `TMDB_TOKEN` secret, TMDB's API Read Access Token. Never in the code, the
  config or the app.
- **Privacy**: titles people save pass through here. Invocation logs and traces are off,
  because both would record the URL with the title in it. The Worker's own logs carry a
  route's kind and a status, never a title.
- **Abuse**: Cloudflare's rate limiting, 300 requests a minute per client address, per
  Cloudflare location and approximate. Unknown routes and parameters get 404 and 400 before
  anything reaches TMDB.
- **Caching**: TMDB's answers are cached by Cloudflare for a day, "not found" for an hour.
  The docs do not say whether this caching applies to a `workers.dev` address; check after
  deploying (see below).

## Set up

Needs Node.js 22 or later and a Cloudflare account.

```bash
npm install
```

```bash
npm test
```

```bash
npx wrangler login
```

```bash
npx wrangler secret put TMDB_TOKEN
```

```bash
npm run deploy
```

`wrangler deploy` prints the Worker's address, such as
`https://mindrop-tmdb.<your-subdomain>.workers.dev`. Set it as `MINDROP_TMDB_PROXY_URL` in
the app's build settings (both the iOS and the Mac target read it into
`MindropTMDBProxyURL` in their Info.plist). The address must be HTTPS, with no path, query or
credentials, or `TMDBClient.configured` ignores it.

For a token used only by the proxy, create a new one in TMDB's API settings rather than
reusing the one in your local Xcode scheme.

## Run locally

Put the token in `.dev.vars`, which Git ignores:

```bash
echo "TMDB_TOKEN=<your token>" > .dev.vars
```

```bash
npm run dev
```

## After deploying

1. A search reaches TMDB: `curl "https://<address>/search/movie?query=Dune&include_adult=false&language=en-US"` returns results.
2. Refusals work: `curl -i "https://<address>/account/1"` is 404 and `curl -i "https://<address>/search/movie?query=Dune&page=2"` is 400.
3. Caching: repeat the first request and compare its time. If it does not get faster,
   `workers.dev` addresses are not cached; a custom domain would be.
4. In the Cloudflare dashboard, Workers Logs shows no request URLs.
