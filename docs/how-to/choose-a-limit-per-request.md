# How-To Choose the Rate Limit per Request?

To apply different rate limits to different requests, subclass the
`AbstractRateLimiterRepository` of your HTTP client,
[for HTTPX][httpx_limiter.httpx.AbstractRateLimiterRepository] or
[for HTTPX2][httpx_limiter.httpx2.AbstractRateLimiterRepository], and pass an instance
to `AsyncMultiRateLimitedTransport.create`. Both methods of the repository receive the
current request:

-   `get_identifier` returns which rate limit applies to the request.
-   `create` returns a new limiter for that identifier.

Requests that share an identifier share a limiter. You are free to ignore the request
and use global information instead. This example limits requests more strictly during
the day:

=== "HTTPX"

    ```python
    from datetime import datetime, timezone

    import httpx
    from httpx_limiter import Rate
    from httpx_limiter.httpx import (
        AbstractRateLimiterRepository,
        AsyncMultiRateLimitedTransport,
    )
    from httpx_limiter.pyrate import PyrateAsyncLimiter


    class DayNightRateLimiterRepository(AbstractRateLimiterRepository):
        """Apply different rate limits based on the time of day."""

        def get_identifier(self, request: httpx.Request) -> str:
            """Identify whether it is currently day or night."""
            if 6 <= datetime.now(tz=timezone.utc).hour < 18:
                return "day"

            return "night"

        def create(self, request: httpx.Request) -> PyrateAsyncLimiter:
            """Create a rate limiter based on the time of day."""
            if self.get_identifier(request) == "day":
                return PyrateAsyncLimiter.create(Rate.create(magnitude=10))

            return PyrateAsyncLimiter.create(Rate.create(magnitude=100))


    async def main():
        async with httpx.AsyncClient(
            transport=AsyncMultiRateLimitedTransport.create(
                repository=DayNightRateLimiterRepository(),
            ),
        ) as client:
            response = await client.get("https://httpbin.org")
    ```

=== "HTTPX2"

    ```python
    from datetime import datetime, timezone

    import httpx2
    from httpx_limiter import Rate
    from httpx_limiter.httpx2 import (
        AbstractRateLimiterRepository,
        AsyncMultiRateLimitedTransport,
    )
    from httpx_limiter.pyrate import PyrateAsyncLimiter


    class DayNightRateLimiterRepository(AbstractRateLimiterRepository):
        """Apply different rate limits based on the time of day."""

        def get_identifier(self, request: httpx2.Request) -> str:
            """Identify whether it is currently day or night."""
            if 6 <= datetime.now(tz=timezone.utc).hour < 18:
                return "day"

            return "night"

        def create(self, request: httpx2.Request) -> PyrateAsyncLimiter:
            """Create a rate limiter based on the time of day."""
            if self.get_identifier(request) == "day":
                return PyrateAsyncLimiter.create(Rate.create(magnitude=10))

            return PyrateAsyncLimiter.create(Rate.create(magnitude=100))


    async def main():
        async with httpx2.AsyncClient(
            transport=AsyncMultiRateLimitedTransport.create(
                repository=DayNightRateLimiterRepository(),
            ),
        ) as client:
            response = await client.get("https://httpbin.org")
    ```

To limit each domain separately, see
[How-To Apply Per-Domain Rate Limits](per-domain-limit.md).
