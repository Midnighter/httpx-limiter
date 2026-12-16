# How-To Use Both Clients Together?

Install both extras, `httpx-limiter[httpx,httpx2]`, to use both integrations in the same
process. The limiters are independent of the HTTP client, so you may even share one
limiter between them. The HTTP objects, however, are **not interchangeable**: an
`httpx_limiter.httpx` transport cannot be used with an `httpx2.AsyncClient`, and a
repository for `httpx.Request` cannot serve `httpx2.Request` objects.

```python
import httpx
import httpx2
from httpx_limiter import Rate
from httpx_limiter.aiolimiter import AiolimiterAsyncLimiter
from httpx_limiter.httpx import AsyncRateLimitedTransport as HTTPXTransport
from httpx_limiter.httpx2 import AsyncRateLimitedTransport as HTTPX2Transport

async def main():
    limiter = AiolimiterAsyncLimiter.create(Rate.create(magnitude=20))

    async with (
        httpx.AsyncClient(transport=HTTPXTransport.create(limiter=limiter)) as old,
        httpx2.AsyncClient(transport=HTTPX2Transport.create(limiter=limiter)) as new,
    ):
        first = await old.get("https://httpbin.org")  # an httpx.Response
        second = await new.get("https://httpbin.org")  # an httpx2.Response
```
