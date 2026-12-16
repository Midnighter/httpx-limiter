# How-To Enforce Several Rates at Once?

To hold requests to more than one rate, for example 10 per second and 100 per minute,
pass all rates to `PyrateAsyncLimiter.create`. Only the pyrate limiter supports several
rates; install it with the `pyrate` extra. List the rates from the shortest to the
longest duration.

=== "HTTPX"

    ```python
    import httpx
    from httpx_limiter import Rate
    from httpx_limiter.httpx import AsyncRateLimitedTransport
    from httpx_limiter.pyrate import PyrateAsyncLimiter

    async def main():
        limiter = PyrateAsyncLimiter.create(
            Rate.create(magnitude=10),  # 10 per second
            Rate.create(magnitude=100, duration=60),  # 100 per minute
        )

        async with httpx.AsyncClient(
            transport=AsyncRateLimitedTransport.create(limiter=limiter),
        ) as client:
            response = await client.get("https://httpbin.org")
    ```

=== "HTTPX2"

    ```python
    import httpx2
    from httpx_limiter import Rate
    from httpx_limiter.httpx2 import AsyncRateLimitedTransport
    from httpx_limiter.pyrate import PyrateAsyncLimiter

    async def main():
        limiter = PyrateAsyncLimiter.create(
            Rate.create(magnitude=10),  # 10 per second
            Rate.create(magnitude=100, duration=60),  # 100 per minute
        )

        async with httpx2.AsyncClient(
            transport=AsyncRateLimitedTransport.create(limiter=limiter),
        ) as client:
            response = await client.get("https://httpbin.org")
    ```

`PyrateAsyncLimiter.create` raises a `ValueError` when the rates are not in a valid
order. The [pyrate-limiter
documentation](https://pyratelimiter.readthedocs.io/en/latest/#defining-rate-limits-and-buckets)
describes which combinations are valid.
