import assert from "node:assert/strict";
import { afterEach, beforeEach, describe, it } from "node:test";
import worker, { upstreamURL } from "../src/index.js";

const BASE = "https://mindrop-tmdb.example.workers.dev";

/** Records what the Worker asked TMDB for, and answers with `reply`. */
function stubTMDB(reply = () => Response.json({ results: [] })) {
  const calls = [];
  globalThis.fetch = async (url, init) => {
    calls.push({ url: String(url), init });
    return reply(url, init);
  };
  return calls;
}

function makeEnv({ allowed = true, token = "test-token" } = {}) {
  const keys = [];
  return {
    keys,
    TMDB_TOKEN: token,
    RATE_LIMITER: {
      async limit({ key }) {
        keys.push(key);
        return { success: allowed };
      },
    },
  };
}

function get(path, headers = {}) {
  return new Request(BASE + path, { headers: { "CF-Connecting-IP": "203.0.113.7", ...headers } });
}

describe("TMDB proxy", () => {
  const realFetch = globalThis.fetch;
  let consoleError;
  beforeEach(() => {
    consoleError = console.error;
    console.error = () => {};
  });
  afterEach(() => {
    globalThis.fetch = realFetch;
    console.error = consoleError;
  });

  it("forwards a search with the token, its parameters sorted, and caching by status", async () => {
    const calls = stubTMDB();
    const env = makeEnv();

    const response = await worker.fetch(
      get("/search/movie?query=Dune&include_adult=false&primary_release_year=2021&language=tr-TR"),
      env,
    );

    assert.equal(response.status, 200);
    assert.deepEqual(await response.json(), { results: [] });
    assert.equal(calls.length, 1);
    assert.equal(
      calls[0].url,
      "https://api.themoviedb.org/3/search/movie?include_adult=false&language=tr-TR&primary_release_year=2021&query=Dune",
    );
    assert.equal(calls[0].init.headers.Authorization, "Bearer test-token");
    assert.ok(calls[0].init.cf.cacheTtlByStatus["200-299"] > 0);
    assert.deepEqual(env.keys, ["203.0.113.7"]);
  });

  it("forwards every route the app uses", async () => {
    stubTMDB();
    const paths = [
      "/search/tv?query=Kurtlar%20Vadisi&include_adult=false&first_air_date_year=2003&language=tr-TR",
      "/find/tt1375666?external_source=imdb_id&language=en-US",
      "/movie/27205?append_to_response=images,credits,videos&include_image_language=tr,en,null&language=tr-TR",
      "/tv/1399?append_to_response=images,videos&include_image_language=en,null&language=zh-Hans-CN",
    ];
    for (const path of paths) {
      const response = await worker.fetch(get(path), makeEnv());
      assert.equal(response.status, 200, path);
    }
  });

  it("never passes on the caller's own Authorization or TMDB's response headers", async () => {
    const calls = stubTMDB(() =>
      new Response("{}", { headers: { "Content-Type": "application/json;charset=utf-8", "Set-Cookie": "a=b", "X-Server": "tmdb" } }),
    );

    const response = await worker.fetch(get("/movie/27205", { Authorization: "Bearer someone-else" }), makeEnv());

    assert.equal(calls[0].init.headers.Authorization, "Bearer test-token");
    assert.equal(response.headers.get("Set-Cookie"), null);
    assert.equal(response.headers.get("X-Server"), null);
    assert.equal(response.headers.get("Content-Type"), "application/json;charset=utf-8");
  });

  it("refuses routes, parameters and values the app does not send", async () => {
    const calls = stubTMDB();
    const refused = {
      "/account/123": 404,
      "/3/search/movie?query=Dune": 404,
      "/movie/27205/account_states": 404,
      "/search/person?query=Nolan": 404,
      "/find/nm0634240?external_source=imdb_id": 404,
      "/search/movie": 400,
      "/search/movie?query=%20": 400,
      "/search/movie?query=Dune&include_adult=true": 400,
      "/search/movie?query=Dune&page=2": 400,
      "/search/movie?query=Dune&query=Arrival": 400,
      "/search/movie?query=Dune&primary_release_year=21": 400,
      "/search/movie?query=Dune&language=../../x": 400,
      "/find/tt1375666": 400,
      "/find/tt1375666?external_source=tvdb_id": 400,
      "/movie/27205?append_to_response=account_states": 400,
      "/movie/27205?append_to_response=images,images": 400,
      "/movie/27205?api_key=leaked": 400,
    };
    for (const [path, status] of Object.entries(refused)) {
      const response = await worker.fetch(get(path), makeEnv());
      assert.equal(response.status, status, path);
    }
    assert.equal(calls.length, 0);
  });

  it("refuses a query longer than any title", async () => {
    stubTMDB();
    const response = await worker.fetch(get(`/search/movie?query=${"a".repeat(201)}`), makeEnv());
    assert.equal(response.status, 400);
  });

  it("answers only GET", async () => {
    const calls = stubTMDB();
    const response = await worker.fetch(new Request(BASE + "/search/movie?query=Dune", { method: "POST" }), makeEnv());
    assert.equal(response.status, 405);
    assert.equal(response.headers.get("Allow"), "GET");
    assert.equal(calls.length, 0);
  });

  it("stops a client over the limit before it reaches TMDB", async () => {
    const calls = stubTMDB();
    const response = await worker.fetch(get("/search/movie?query=Dune"), makeEnv({ allowed: false }));
    assert.equal(response.status, 429);
    assert.equal(response.headers.get("Retry-After"), "60");
    assert.equal(calls.length, 0);
  });

  it("says it is not configured when the token secret is missing", async () => {
    const calls = stubTMDB();
    const response = await worker.fetch(get("/search/movie?query=Dune"), makeEnv({ token: "" }));
    assert.equal(response.status, 503);
    assert.equal(calls.length, 0);
  });

  it("passes TMDB's errors through and reports an unreachable TMDB as 502", async () => {
    stubTMDB(() => Response.json({ status_message: "Invalid API key" }, { status: 401 }));
    assert.equal((await worker.fetch(get("/movie/1"), makeEnv())).status, 401);

    globalThis.fetch = async () => {
      throw new Error("network down");
    };
    assert.equal((await worker.fetch(get("/movie/1"), makeEnv())).status, 502);
  });

  it("logs no titles", async () => {
    const lines = [];
    console.error = (line) => lines.push(line);
    stubTMDB(() => new Response("{}", { status: 500 }));

    await worker.fetch(get("/search/movie?query=My%20Secret%20Title"), makeEnv());

    assert.equal(lines.length, 1);
    assert.ok(!lines[0].includes("Secret"));
    assert.deepEqual(JSON.parse(lines[0]), { message: "TMDB refused", route: "search", status: 500 });
  });

  it("builds the same TMDB URL for the same lookup in any parameter order", () => {
    const a = upstreamURL(new URL(BASE + "/movie/1?language=en-US&append_to_response=images")).url;
    const b = upstreamURL(new URL(BASE + "/movie/1?append_to_response=images&language=en-US")).url;
    assert.equal(String(a), String(b));
  });
});
