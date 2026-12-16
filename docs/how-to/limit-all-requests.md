# How-To Limit All Requests of a Client?

To apply one rate limit to every request a client sends, create a limiter and pass it to
`AsyncRateLimitedTransport.create`. This example allows twenty requests per second:

=== "HTTPX"

    ```python
    import httpx
    from httpx_limiter import Rate
    from httpx_limiter.httpx import AsyncRateLimitedTransport
    from httpx_limiter.pyrate import PyrateAsyncLimiter

    async def main():
        limiter = PyrateAsyncLimiter.create(Rate.create(magnitude=20))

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
        limiter = PyrateAsyncLimiter.create(Rate.create(magnitude=20))

        async with httpx2.AsyncClient(
            transport=AsyncRateLimitedTransport.create(limiter=limiter),
        ) as client:
            response = await client.get("https://httpbin.org")
    ```

`AiolimiterAsyncLimiter.create` from `httpx_limiter.aiolimiter` takes the same `Rate`.
The [explanation](../explanation.md#how-a-limiter-paces-requests) describes how the two
limiters differ.

## Prevent bursts

The magnitude of a rate is also the number of requests that may pass at once. To allow
no bursts, set the magnitude to one and the duration to the inverse of your desired
rate. For twenty requests per second, set the magnitude to 1 and the duration to 0.05
seconds:

```python
from httpx_limiter import Rate

Rate.create(magnitude=1, duration=1/20)
```
