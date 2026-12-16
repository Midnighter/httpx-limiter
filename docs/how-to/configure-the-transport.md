# How-To Configure the Underlying Transport?

To set connection options such as connection limits or connection retries, pass them to
`AsyncRateLimitedTransport.create` or `AsyncMultiRateLimitedTransport.create` as keyword
arguments. Both forward them to the `AsyncHTTPTransport` of the selected client. The
accepted keywords are described by the
[`HTTPXAsyncHTTPTransportKeywordArguments`][httpx_limiter.httpx.HTTPXAsyncHTTPTransportKeywordArguments]
type of `httpx_limiter.httpx` and the
[matching type][httpx_limiter.httpx2.HTTPXAsyncHTTPTransportKeywordArguments] of
`httpx_limiter.httpx2`. Types such as `Limits` and `Proxy` must come from the selected
client.

=== "HTTPX"

    ```python
    import httpx
    from httpx_limiter import Rate
    from httpx_limiter.aiolimiter import AiolimiterAsyncLimiter
    from httpx_limiter.httpx import AsyncRateLimitedTransport

    async def main():
        limiter = AiolimiterAsyncLimiter.create(Rate.create(magnitude=20))
        transport = AsyncRateLimitedTransport.create(
            limiter=limiter,
            limits=httpx.Limits(max_connections=10),
            retries=2,
        )
        async with httpx.AsyncClient(transport=transport) as client:
            response = await client.get("https://httpbin.org")
    ```

=== "HTTPX2"

    ```python
    import httpx2
    from httpx_limiter import Rate
    from httpx_limiter.aiolimiter import AiolimiterAsyncLimiter
    from httpx_limiter.httpx2 import AsyncRateLimitedTransport

    async def main():
        limiter = AiolimiterAsyncLimiter.create(Rate.create(magnitude=20))
        transport = AsyncRateLimitedTransport.create(
            limiter=limiter,
            limits=httpx2.Limits(max_connections=10),
            retries=2,
        )
        async with httpx2.AsyncClient(transport=transport) as client:
            response = await client.get("https://httpbin.org")
    ```
