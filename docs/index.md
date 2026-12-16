# HTTPX Limiter

A lightweight package that provides rate-limited httpx and httpx2 transports.

## Installation

The package is published on [PyPI](https://pypi.org/project/httpx-limiter/). Plain
`pip install httpx-limiter` installs only the shared core, which contains no HTTP
client. Select the HTTP client you use with an extra, `httpx` or `httpx2`, and normally
also a rate limiter backend, `aiolimiter` or `pyrate`.

```sh
pip install 'httpx-limiter[httpx,aiolimiter]'
pip install 'httpx-limiter[httpx2,pyrate]'
```

To use both HTTP clients in the same process, install both extras.

```sh
pip install 'httpx-limiter[httpx,httpx2,aiolimiter]'
```

There is no automatic fallback: you choose the integration explicitly by importing from
`httpx_limiter.httpx` or from `httpx_limiter.httpx2`.

The [tutorial](tutorial.md) walks you through limiting your first requests. The
[how-to guides](how-to/limit-all-requests.md) cover tasks such as per-domain limits and
combining limits with retries, the [explanation](explanation.md) describes how the
limiters pace requests, and the [API reference](api.md) lists every public class.

## Copyright

-   Copyright © 2024, 2025 Moritz E. Beber.
-   Free software distributed under the [Apache Software License
    2.0](https://www.apache.org/licenses/LICENSE-2.0.html).
