# About rate limiting

HTTPX Limiter rate-limits requests inside the transport, the layer that an HTTP client
hands each request to. Your client and calling code stay unchanged, and every request
the client sends passes the limit, including each hop of a redirect that it follows.

## Where the limit applies

A rate-limited transport wraps another transport, normally the client's own
`AsyncHTTPTransport`. Before it passes a request on, it enters a limiter, which waits
until the limit allows another request. Requests are delayed, never rejected, and a
request counts against the limit even when it fails afterwards.

The limit governs how often requests start, not how many run at the same time. A slow
response does not hold back concurrent requests once the limiter lets them through. To
bound the number of open connections, configure the wrapped transport's connection
limits instead.

Wrapping, instead of subclassing the client's transport, keeps the limiter and the
transport independent, so that you can stack the transport with others, such as a
retrying transport ([ADR001](adr/adr001-use-composition-over-inheritance.md)). The
wrapper forwards its lifecycle: closing it closes the transport it wraps.

## How a limiter paces requests

Both limiters let at most the magnitude of a `Rate` pass within its duration. The
magnitude is therefore also the size of a burst: an idle client may send that many
requests at once before the limiter starts to space them. A rate of 1 per 0.5 seconds
allows the same average as 2 per second without the burst.

The two backends differ in how they make room for the next request:

-   aiolimiter is a leaky bucket that drains continuously. At 2 per second, a third
    request waits half a second, and later requests follow every half second. After a
    pause, the bucket has partly drained, so the next requests pass sooner. It supports
    one rate per limiter and works in Pyodide.
-   pyrate-limiter counts requests in a sliding window: each request frees its place
    one duration after it passed. After a burst at 2 per second, requests therefore
    pass in pairs, one pair per second, while requests that were spread out keep their
    spacing. It can enforce several rates at once, such as 10 per second and 100 per
    minute, but it depends on `multiprocessing`, which Pyodide lacks.

Both keep their state in memory, so a limit applies within one process. Two processes
or two machines with the same rate together send twice as many requests.

## One limiter per identifier

`AsyncRateLimitedTransport` sends every request through one limiter.
`AsyncMultiRateLimitedTransport` asks a repository for the limiter of each request. The
repository turns the request into an identifier, such as its host, and creates a
limiter the first time it sees that identifier. Later requests with the same identifier
share that limiter, and requests with different identifiers do not wait for each other.

The repository keeps every limiter it created for as long as it lives. Identifiers
should therefore come from a small set, such as hosts or API keys, not from values that
change with every request. The repository is an abstract base class, so that every
subclass inherits this caching and only decides how to identify a request and which
limiter to create
([ADR003](adr/adr003-define-the-limiter-and-repository-interfaces-as-abstract-base-classes.md)).

## What a local limit cannot do

A client-side limit only knows about the requests of its own process. The server may
count requests from other clients, change its limit, or measure time differently, and
answer `429 Too Many Requests` anyway. The limiter is the first line of defense;
retrying such responses is the second, and the retrying transport belongs outside the
rate-limited one, so that every retry also waits for the limiter.

## One integration per client

HTTPX and HTTPX2 define separate, incompatible classes, so each has its own
integration, `httpx_limiter.httpx` and `httpx_limiter.httpx2`, with the same transports
and repository. The limiters and `Rate` do not depend on an HTTP client, so one limiter
can serve transports of both clients and share its budget between them
([ADR002](adr/adr002-provide-one-integration-per-http-client.md)).
