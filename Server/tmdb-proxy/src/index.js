/**
 * Mindrop's TMDB proxy: the app's film and TV lookups go through here, so the TMDB API
 * token stays on Cloudflare as a secret and never ships inside the app.
 *
 * It forwards only the five TMDB v3 routes the app uses, with only the parameters the app
 * sends, so it cannot be used as a general way into TMDB. Titles people save pass through
 * it: it logs no URLs, queries or titles, only a route's kind and a status on failure.
 */

const TMDB = "https://api.themoviedb.org/3";

/** One-day cache for answers, a short one for "not found", none for failures. */
const CACHE_BY_STATUS = { "200-299": 86400, 404: 3600, "500-599": 0 };

const isYear = (value) => /^\d{4}$/.test(value);
// A BCP 47 tag as Apple's preferred languages give it: en-US, tr-TR, zh-Hans-CN.
const isLanguage = (value) => value.length <= 35 && /^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$/.test(value);
const isQuery = (value) => value.trim().length > 0 && value.length <= 200;
const isCommaList = (value, allowed, maxCount) => {
  const items = value.split(",");
  return items.length <= maxCount && new Set(items).size === items.length && items.every((item) => allowed(item));
};

/**
 * The routes and parameters `TMDBClient` sends, and nothing else.
 * @type {{ kind: string, pattern: RegExp, params: Record<string, (value: string) => boolean>, required: string[] }[]}
 */
const ROUTES = [
  {
    kind: "search",
    pattern: /^\/search\/(movie|tv)$/,
    params: {
      query: isQuery,
      include_adult: (value) => value === "false",
      primary_release_year: isYear,
      first_air_date_year: isYear,
      language: isLanguage,
    },
    required: ["query"],
  },
  {
    kind: "find",
    pattern: /^\/find\/tt\d{7,12}$/,
    params: {
      external_source: (value) => value === "imdb_id",
      language: isLanguage,
    },
    required: ["external_source"],
  },
  {
    kind: "details",
    pattern: /^\/(movie|tv)\/\d{1,10}$/,
    params: {
      append_to_response: (value) => isCommaList(value, (item) => ["images", "credits", "videos"].includes(item), 3),
      include_image_language: (value) => isCommaList(value, (item) => item === "null" || /^[a-z]{2,3}$/.test(item), 5),
      language: isLanguage,
    },
    required: [],
  },
];

/**
 * The TMDB URL for an allowed request, its parameters sorted so equal lookups share a
 * cache entry. Null when the route, a parameter or a value is not one the app sends.
 * @param {URL} url
 */
export function upstreamURL(url) {
  const route = ROUTES.find((candidate) => candidate.pattern.test(url.pathname));
  if (!route) return { route: null, url: null };
  const seen = new Set();
  for (const [name, value] of url.searchParams) {
    const isValid = route.params[name];
    if (!isValid || seen.has(name) || !isValid(value)) return { route, url: null };
    seen.add(name);
  }
  if (!route.required.every((name) => seen.has(name))) return { route, url: null };
  const upstream = new URL(TMDB + url.pathname);
  for (const name of [...seen].sort()) upstream.searchParams.set(name, url.searchParams.get(name));
  return { route, url: upstream };
}

/** @param {number} status @param {string} message @param {Record<string, string>} [headers] */
function failure(status, message, headers = {}) {
  return Response.json({ error: message }, { status, headers: { "Cache-Control": "no-store", ...headers } });
}

export default {
  /**
   * @param {Request} request
   * @param {{ TMDB_TOKEN?: string, RATE_LIMITER: { limit(options: { key: string }): Promise<{ success: boolean }> } }} env
   */
  async fetch(request, env) {
    if (request.method !== "GET") return failure(405, "Method not allowed", { Allow: "GET" });

    const { route, url } = upstreamURL(new URL(request.url));
    if (!route) return failure(404, "Not found");
    if (!url) return failure(400, "Unsupported request");

    if (!env.TMDB_TOKEN) {
      console.error(JSON.stringify({ message: "TMDB_TOKEN is not set" }));
      return failure(503, "Not configured");
    }

    // Per Cloudflare location and approximate. The app has no account, so the address is
    // the only key: generous enough for a library's first lookup, low enough to stop a
    // script using this as free TMDB access.
    const client = request.headers.get("CF-Connecting-IP") ?? "unknown";
    const { success } = await env.RATE_LIMITER.limit({ key: client });
    if (!success) return failure(429, "Too many requests", { "Retry-After": "60" });

    let response;
    try {
      response = await fetch(url, {
        headers: { Authorization: `Bearer ${env.TMDB_TOKEN}`, Accept: "application/json" },
        cf: { cacheTtlByStatus: CACHE_BY_STATUS },
      });
    } catch (error) {
      console.error(JSON.stringify({ message: "TMDB unreachable", route: route.kind, error: String(error) }));
      return failure(502, "TMDB unreachable");
    }
    if (!response.ok) {
      console.error(JSON.stringify({ message: "TMDB refused", route: route.kind, status: response.status }));
    }

    // Streamed through, with only the headers the app needs: none of TMDB's own.
    return new Response(response.body, {
      status: response.status,
      headers: {
        "Content-Type": response.headers.get("Content-Type") ?? "application/json",
        "Cache-Control": "no-store",
      },
    });
  },
};
