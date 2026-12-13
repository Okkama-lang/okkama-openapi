# openapi

OpenAPI 3.1 documents for Okkama web applications, written from what the code declares about each operation, checked
against the application's real routes, and served (if you choose) as `/openapi.json` with Swagger UI. Pure Okkama
(0.7.5 or later).

Nothing is guessed: a handler's inputs and outputs are not visible from its code, so each operation's parameters,
body and responses are declared next to the routes. What the package does is keep that declaration honest: it
refuses an inconsistent document and compares it with the routes the application actually serves.

## Installation

```toml
[dependencies]
openapi = { path = "../okkama-openapi", version = "0.1.0" }
```

with this repository checked out beside your project; `blade sync` installs it into `pkg/openapi`.

## Describing operations

```typescript
let note = SchemaObject(
    properties: [
        SchemaProperty(name: "id", schema: SchemaInteger(), required: true),
        SchemaProperty(name: "body", schema: SchemaString(), required: true)
    ]
);
let document = OpenApiDocument(
    title: "Notes",
    version: "1.0.0",
    operations: [
        OpenApiOperation(
            method: Method.get,
            path: "/notes/:id",
            id: "showNote",
            parameters: [OpenApiParameter(name: "id", place: ParameterPlace.path, schema: SchemaInteger())],
            responses: [
                OpenApiResponse(status: 200, description: "The note", schema: [SchemaReference("Note")]),
                OpenApiResponse(status: 404, description: "No such note")
            ]
        )
    ],
    components: [OpenApiComponent(name: "Note", schema: note)]
);
```

- **Paths** may be written as the routes write them: `/notes/:id`, `/notes/{id}` and `/files/*rest` all become
  `{id}` and `{rest}` in the document.
- **Schemas** (`openapi/schema`) are JSON Schema 2020-12: `SchemaString(format:)`, `SchemaInteger`, `SchemaNumber`,
  `SchemaBoolean`, `SchemaArray(items)`, `SchemaObject(properties:)` (no other properties allowed) and
  `SchemaReference(name)` for `#/components/schemas/name`.
- **Inputs**: `OpenApiParameter` in the path (always required), the query or a header; `OpenApiRequest` for a body
  (`application/json` by default).
- **Output** is deterministic: paths sorted, methods in OpenAPI's order, responses by status, members in a fixed
  order. `document.text()` is the JSON indented by two spaces; the same declaration gives the same bytes.

## Checking

`document.problems()` lists what is inconsistent on its own: a `{name}` in the path without a declared path parameter
(or the other way round), a status outside 100–599 or described twice, an operation without responses, an operation
id that is empty, not `[A-Za-z0-9_.-]`, or repeated, a repeated method and path, a repeated component, and a
reference to a component that does not exist.

`OpenApiRoutesCheck(document:, routes:, private:).problems()` compares it with the routes themselves, the same
`WebRouting` values the application serves: a documented operation with no route, a route that is not documented,
and a route under one of the `private` prefixes that is documented. Put it in a test:

```typescript
test "the API document matches the routes" {
    let api = NotesApi();
    test.is(api.document().problems(), []);
    test.is(OpenApiRoutesCheck(document: api.document(), routes: api.routes(), private: ["/admin"]).problems(), []);
}
```

## Serving (opt-in)

```typescript
let docs is @WebRouting = [Scope("/api-docs", OpenApiServing(document: document, ui: true).routes())];
WebRoutes(api.routes() + docs...)
```

`/api-docs/openapi.json` answers the document with `Cache-Control: no-cache`. With `ui: true`, `/api-docs` is a
Swagger UI page: version 5.17.14 of `swagger-ui-dist` from jsDelivr, both assets with subresource integrity hashes,
started by a small script served beside it, under a Content-Security-Policy that allows only that CDN and the page's
own origin (no inline script). Nothing is served unless these routes are added, so production can leave them out, or
put them behind the same authentication as the rest. The document holds only what you declared: credentials,
private routes and handler internals never reach it.

## Example

`examples/notes_api.ok` declares a small notes API, its routes (with a private `/admin` scope) and its document;
`examples/notes.ok` serves it on 127.0.0.1:8000 with the docs under `/api-docs`, or prints the document with
`blade run -- --openapi`. `examples/notes.openapi.json` is that output.

## Tests

```sh
scripts/okkama-tests.sh    # clean Blade project, blade build, the printed document compared, the suites
```

The suites run the document against the example's routes, check every kind of problem, the bytes of the output and
how the document and Swagger UI are served (`WebTestClient`, no sockets). CI also validates the example's document
with `openapi-spec-validator` 0.7.2 against OpenAPI 3.1.

Not included: code generation, schema inference from handlers, and publishing to a registry.

## License

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <https://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or <https://opensource.org/licenses/MIT>)

at your option.

Unless you explicitly state otherwise, any contribution intentionally submitted for inclusion in this package by you,
as defined in the Apache-2.0 license, shall be dual licensed as above, without any additional terms or conditions.
