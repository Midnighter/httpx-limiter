# How-To Migrate from Versions Before 0.7?

Version 0.7 moved the HTTP-specific classes out of the package root and made `httpx` an
optional dependency. Install `httpx-limiter[httpx]` instead of `httpx-limiter` and
change your imports. `Rate`, `AbstractAsyncLimiter`, and the limiter implementations
keep their import paths.

```diff
-from httpx_limiter import AsyncRateLimitedTransport, Rate
+from httpx_limiter import Rate
+from httpx_limiter.httpx import AsyncRateLimitedTransport
```

The same applies to `AsyncMultiRateLimitedTransport`, `AbstractRateLimiterRepository`,
and `HTTPXAsyncHTTPTransportKeywordArguments`. For HTTPX2, import them from
`httpx_limiter.httpx2` instead.
