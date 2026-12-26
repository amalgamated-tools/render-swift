# render-swift

A Swift client for the [Render public API](https://api-docs.render.com).

> **Unofficial.** This project is not made, endorsed or supported by Render. For Render's official
> SDKs (currently TypeScript and Python), see [render-oss/sdk](https://github.com/render-oss/sdk).

The client is generated from Render's OpenAPI spec with
[swift-openapi-generator](https://github.com/apple/swift-openapi-generator). It covers every
operation in that spec. A thin hand-written layer adds what the generator can't provide:

- API-key and OAuth device-grant authentication
- Retries with backoff, and HTTP errors mapped to a typed `RenderError`
- Cursor pagination as an `AsyncSequence`
- Live log tailing over WebSocket and task-run completions over server-sent events
- Metrics queries, and decoding of Render's microsecond-precision timestamps
- Optional Keychain storage for credentials

## Requirements

- Swift 6.0 or later
- iOS 18 or macOS 15 or later

## Installation

Add the package to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/amalgamated-tools/render-swift", .upToNextMinor(from: "0.3.0")),
],
targets: [
    .target(name: "MyApp", dependencies: [
        .product(name: "RenderAPI", package: "render-swift"),
    ]),
]
```

In Xcode, choose **File › Add Package Dependencies…** and enter the repository URL.

## Usage

```swift
import RenderAPI

let client = RenderClient(apiKeyProvider: StaticAPIKeyProvider("rnd_…"))

// Every operation in the spec is available on `client.api`.
let page = try await client.api.listServices(query: .init(limit: 20)).ok.body.json

// Walk all pages.
let services = CursorPaginator(pageSize: 50) { cursor, limit in
    try await client.api.listServices(query: .init(cursor: cursor, limit: limit)).ok.body.json
} unwrap: { (element: Components.Schemas.ServiceWithCursor) in
    (element.service, element.cursor)
}
for try await service in services {
    print(service.name)
}
```

The API key is read through an `APIKeyProvider` on every request, so you can swap or remove the
key without rebuilding the client. To keep the key in the Keychain, give it a service name of
your own:

```swift
let keychain = Keychain(service: "com.example.MyApp.renderAPIKey")
let client = RenderClient(apiKeyProvider: KeychainAPIKeyProvider(keychain: keychain))
```

Failed requests throw `RenderError`, after any retries.

## How the client is generated

Render's spec doesn't always match what the live API sends. The fixes live in
[render-openapi](https://github.com/amalgamated-tools/render-openapi), which patches the spec and
publishes it as dated releases shared by every SDK. This repo pins one release in
`render-openapi.version`. `Scripts/generate-api.sh` downloads that release's `openapi.json` and
generates the Swift code from it. The spec and the generated code (`Sources/RenderAPI/Generated`)
are both committed, so an update shows up as a reviewable diff.

To regenerate, from the pinned release or from a newer one:

```sh
Scripts/generate-api.sh             # pinned release
Scripts/generate-api.sh 2026.12.20  # a specific release; updates the pin
swift test
```

A scheduled workflow checks for a newer render-openapi release every day and, if there is one,
opens a pull request with the new operations listed and the test results.

## Testing your own code

The `RenderAPITestSupport` product provides stub transports for the REST API, log streams,
server-sent events and OAuth, so you can test code that uses `RenderClient` without network
access.

## License

[MIT](LICENSE)
