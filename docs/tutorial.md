# Limit your first requests

In this tutorial, we will put a rate limit on an HTTP client and watch it slow requests
down. By the end, you will have a client that spaces its requests evenly and gives each
host its own limit, and you will have seen the timing of every request in your
terminal.

We work offline. Instead of a real server, we use a small stand-in that answers every
request at once, so that the only delays you see come from the limit.

## Before you begin

You need Python 3.11 or later and the HTTP client of your choice. Install HTTPX Limiter
with the extra that matches your client and the `aiolimiter` extra:

=== "HTTPX"

    ```sh
    pip install 'httpx-limiter[httpx,aiolimiter]'
    ```

=== "HTTPX2"

    ```sh
    pip install 'httpx-limiter[httpx2,aiolimiter]'
    ```

Pick the matching tab in every step below and stay with it. Each code block is a
complete script. Save it in a file, for example `limit.py`, and run it with
`python limit.py`.

## Step 1: Send requests without a limit

First, we send four requests to the stand-in server and print how many seconds have
passed after each one. The stand-in server is a `MockTransport` that answers every
request with status 200.

=== "HTTPX"

    ```python
    import asyncio
    import time

    import httpx


    def stand_in_server(request):
        return httpx.Response(200, request=request)


    async def main():
        transport = httpx.MockTransport(stand_in_server)

        async with httpx.AsyncClient(transport=transport) as client:
            start = time.monotonic()
            for _ in range(4):
                await client.get("https://api.example.com/data")
                print(f"{time.monotonic() - start:.1f} s")


    if __name__ == "__main__":
        asyncio.run(main())
    ```

=== "HTTPX2"

    ```python
    import asyncio
    import time

    import httpx2


    def stand_in_server(request):
        return httpx2.Response(200, request=request)


    async def main():
        transport = httpx2.MockTransport(stand_in_server)

        async with httpx2.AsyncClient(transport=transport) as client:
            start = time.monotonic()
            for _ in range(4):
                await client.get("https://api.example.com/data")
                print(f"{time.monotonic() - start:.1f} s")


    if __name__ == "__main__":
        asyncio.run(main())
    ```


You should see:

```text
0.0 s
0.0 s
0.0 s
0.0 s
```

All four requests finish immediately. A real server that allows only a few requests per
second might reject most of them.

## Step 2: Add a rate limit

Now we wrap the stand-in server in a rate-limited transport. Its limiter allows two
requests per second:

=== "HTTPX"

    ```python
    import asyncio
    import time

    import httpx
    from httpx_limiter import Rate
    from httpx_limiter.aiolimiter import AiolimiterAsyncLimiter
    from httpx_limiter.httpx import AsyncRateLimitedTransport


    def stand_in_server(request):
        return httpx.Response(200, request=request)


    async def main():
        transport = AsyncRateLimitedTransport(
            limiter=AiolimiterAsyncLimiter.create(Rate.create(magnitude=2)),
            transport=httpx.MockTransport(stand_in_server),
        )

        async with httpx.AsyncClient(transport=transport) as client:
            start = time.monotonic()
            for _ in range(4):
                await client.get("https://api.example.com/data")
                print(f"{time.monotonic() - start:.1f} s")


    if __name__ == "__main__":
        asyncio.run(main())
    ```

=== "HTTPX2"

    ```python
    import asyncio
    import time

    import httpx2
    from httpx_limiter import Rate
    from httpx_limiter.aiolimiter import AiolimiterAsyncLimiter
    from httpx_limiter.httpx2 import AsyncRateLimitedTransport


    def stand_in_server(request):
        return httpx2.Response(200, request=request)


    async def main():
        transport = AsyncRateLimitedTransport(
            limiter=AiolimiterAsyncLimiter.create(Rate.create(magnitude=2)),
            transport=httpx2.MockTransport(stand_in_server),
        )

        async with httpx2.AsyncClient(transport=transport) as client:
            start = time.monotonic()
            for _ in range(4):
                await client.get("https://api.example.com/data")
                print(f"{time.monotonic() - start:.1f} s")


    if __name__ == "__main__":
        asyncio.run(main())
    ```


Run the script again. This time, you should see:

```text
0.0 s
0.0 s
0.5 s
1.0 s
```

The first two requests still pass at once, and then the limiter lets one request through
every half second. The client code did not change; only its transport did.

## Step 3: Spread the requests evenly

A rate of two per second allows a burst of two requests. To keep the same average
without the burst, we allow one request per half second instead:

=== "HTTPX"

    ```python
    import asyncio
    import time

    import httpx
    from httpx_limiter import Rate
    from httpx_limiter.aiolimiter import AiolimiterAsyncLimiter
    from httpx_limiter.httpx import AsyncRateLimitedTransport


    def stand_in_server(request):
        return httpx.Response(200, request=request)


    async def main():
        transport = AsyncRateLimitedTransport(
            limiter=AiolimiterAsyncLimiter.create(
                Rate.create(magnitude=1, duration=0.5),
            ),
            transport=httpx.MockTransport(stand_in_server),
        )

        async with httpx.AsyncClient(transport=transport) as client:
            start = time.monotonic()
            for _ in range(4):
                await client.get("https://api.example.com/data")
                print(f"{time.monotonic() - start:.1f} s")


    if __name__ == "__main__":
        asyncio.run(main())
    ```

=== "HTTPX2"

    ```python
    import asyncio
    import time

    import httpx2
    from httpx_limiter import Rate
    from httpx_limiter.aiolimiter import AiolimiterAsyncLimiter
    from httpx_limiter.httpx2 import AsyncRateLimitedTransport


    def stand_in_server(request):
        return httpx2.Response(200, request=request)


    async def main():
        transport = AsyncRateLimitedTransport(
            limiter=AiolimiterAsyncLimiter.create(
                Rate.create(magnitude=1, duration=0.5),
            ),
            transport=httpx2.MockTransport(stand_in_server),
        )

        async with httpx2.AsyncClient(transport=transport) as client:
            start = time.monotonic()
            for _ in range(4):
                await client.get("https://api.example.com/data")
                print(f"{time.monotonic() - start:.1f} s")


    if __name__ == "__main__":
        asyncio.run(main())
    ```


You should see:

```text
0.0 s
0.5 s
1.0 s
1.5 s
```

Every request now waits its turn, half a second after the one before.

## Step 4: Give each host its own limit

Finally, we send requests to two hosts at the same time and give each host its own
limit. A repository decides which limiter a request uses: `get_identifier` names the
limit that applies, here the host, and `create` builds a limiter the first time the
repository sees that name. We use it with `AsyncMultiRateLimitedTransport` and send six
requests at once with `asyncio.gather`:

=== "HTTPX"

    ```python
    import asyncio
    import time

    import httpx
    from httpx_limiter import Rate
    from httpx_limiter.aiolimiter import AiolimiterAsyncLimiter
    from httpx_limiter.httpx import (
        AbstractRateLimiterRepository,
        AsyncMultiRateLimitedTransport,
    )


    def stand_in_server(request):
        return httpx.Response(200, request=request)


    class PerHostRepository(AbstractRateLimiterRepository):
        def get_identifier(self, request: httpx.Request) -> str:
            return request.url.host

        def create(self, request: httpx.Request) -> AiolimiterAsyncLimiter:
            return AiolimiterAsyncLimiter.create(Rate.create(magnitude=1, duration=0.5))


    async def fetch(client, url, start):
        response = await client.get(url)
        print(f"{time.monotonic() - start:.1f} s {response.request.url.host}")


    async def main():
        transport = AsyncMultiRateLimitedTransport(
            repository=PerHostRepository(),
            transport=httpx.MockTransport(stand_in_server),
        )

        async with httpx.AsyncClient(transport=transport) as client:
            start = time.monotonic()
            urls = ["https://one.example.com", "https://two.example.com"] * 3
            await asyncio.gather(*(fetch(client, url, start) for url in urls))


    if __name__ == "__main__":
        asyncio.run(main())
    ```

=== "HTTPX2"

    ```python
    import asyncio
    import time

    import httpx2
    from httpx_limiter import Rate
    from httpx_limiter.aiolimiter import AiolimiterAsyncLimiter
    from httpx_limiter.httpx2 import (
        AbstractRateLimiterRepository,
        AsyncMultiRateLimitedTransport,
    )


    def stand_in_server(request):
        return httpx2.Response(200, request=request)


    class PerHostRepository(AbstractRateLimiterRepository):
        def get_identifier(self, request: httpx2.Request) -> str:
            return request.url.host

        def create(self, request: httpx2.Request) -> AiolimiterAsyncLimiter:
            return AiolimiterAsyncLimiter.create(Rate.create(magnitude=1, duration=0.5))


    async def fetch(client, url, start):
        response = await client.get(url)
        print(f"{time.monotonic() - start:.1f} s {response.request.url.host}")


    async def main():
        transport = AsyncMultiRateLimitedTransport(
            repository=PerHostRepository(),
            transport=httpx2.MockTransport(stand_in_server),
        )

        async with httpx2.AsyncClient(transport=transport) as client:
            start = time.monotonic()
            urls = ["https://one.example.com", "https://two.example.com"] * 3
            await asyncio.gather(*(fetch(client, url, start) for url in urls))


    if __name__ == "__main__":
        asyncio.run(main())
    ```


You should see:

```text
0.0 s one.example.com
0.0 s two.example.com
0.5 s one.example.com
0.5 s two.example.com
1.0 s one.example.com
1.0 s two.example.com
```

Each host gets one request per half second, and neither host waits for the other. With
a single limiter for both, the six requests would have taken 2.5 seconds.

## What you've built

You have a client whose transport paces its requests, first with one limit for all
requests and then with one limit per host. Along the way, you have seen that a rate
allows a burst as large as its magnitude, and how to avoid it.

## Next steps

Outside this tutorial, you do not build the inner transport yourself.
`AsyncRateLimitedTransport.create(limiter=...)` and
`AsyncMultiRateLimitedTransport.create(repository=...)` create the client's network
transport for you.

-   The [how-to guides](how-to/limit-all-requests.md) show how to solve specific tasks,
    such as [per-domain limits](how-to/per-domain-limit.md) or
    [combining limits with retries](how-to/combine-retries.md).
-   The [explanation](explanation.md) describes how the limiters pace requests and what
    a local limit cannot prevent.
-   The [API reference](api.md) lists every public class.
