# Backend architecture rules

Group BE. Applies to the `backend` repo (.NET 10 LTS).

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| BE-01 | Dependencies point one way: Domain <- Application <- Infrastructure <- host. Domain references no other project and no infrastructure package. | Business rules stay testable and free of framework detail. | Architecture test project. |
| BE-02 | The two hosts, `Api` and `Ingestion`, share the same three layers. Code inside each layer is split into module folders. Each host loads only the modules it needs, and a module never reaches into another module's internals. The hosts never reference each other; they talk over gRPC and RabbitMQ. | One set of layers keeps the solution small; module folders keep the split into services cheap later. | Architecture test project; review of module boundaries. |
| BE-03 | The command and query dispatcher, the outbox and the message consumer are written in this repo as thin layers. Mediator, messaging and mapping frameworks on the package deny list are not used. | Those libraries moved to commercial terms (CORE-01), and the thin layers are small enough to own and to read. | Package-name check in the `licences` CI job; review. |
| BE-04 | Types generated from `.proto` files stay out of Domain and Application. They are mapped at the Infrastructure and host edge. | A wire format must not leak into business code. | Architecture test project. |
| BE-05 | Nullable reference types are on and warnings are errors in every project. | The compiler finds the whole class of null bugs for free. | `Directory.Build.props`; warning-free build in the `build` CI job. |
| BE-06 | The Aspire AppHost registers projects with `AddDotnetProject` and starts Postgres, Valkey, RabbitMQ, the Grafana LGTM container and both hosts. One command brings up the whole local environment. | A new contributor reaches a running system without a checklist. | AppHost build in the `build` CI job; local run by review. |
