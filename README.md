# MCP Deployment Architecture

> **Update, November 2026:** the implementation of this architecture now lives in [Canopy](https://github.com/danielrosehill/Canopy). These notes are kept for background.

Living documentation of the MCP (Model Context Protocol) deployment architecture used across Daniel Rosehill's agentic AI setup.

This repository describes the **current** architecture. Dated snapshots of earlier iterations live under [`iterations/`](iterations/), and a version-to-version diff in [`CHANGELOG.md`](CHANGELOG.md) — the README is kept clean of changelog so it always shows the latest model.

![Skills first, one index, one connection](diagrams/v5/1-one-index.png)

**Current version: v5** ([snapshot](iterations/v5-2026-10-27.md)) — skills are the primary capability surface. A plugin catalogue indexes skills *and* gateway tools in one search, MCP servers are kept only for what a skill and a shell can't do, and every agent harness connects the same way. Open: hosted-client reliability, a UI, and a skills gap in third-party tools.

## What this repo is

This is a documentation repository, not a code repository. It captures the current shape of the deployment, the reasoning behind it, and — under `iterations/` — the trajectory.

The architecture is a **work in progress** that is updated periodically. Approaches change as MCP itself evolves and as the practical edges of file transfer, authentication, tool discovery, and aggregation push back.

## Goals

The end goal — not yet fully realised — is a capability layer **decoupled from any single agentic framework**: one set of skills and tools, reachable from any device and any AI client. By v5 that holds for every shell-capable agent harness (Claude Code, Codex, OpenCode). It does not yet hold reliably for hosted chat clients (see [Open problems](#open-problems)).

The recurring problem areas this architecture is trying to address:

- **Context cost** — thousands of skills and hundreds of tools must be available without being loaded.
- **Tool and skill discovery** — finding the right procedure and the right tool for a task in one step.
- **Authentication** — one credential per client, and auth that hosted clients can complete unaided.
- **File transfer** — MCP's JSON-RPC has no binary channel; tools that take file paths assume server-local filesystems.

## Current architecture

### Two kinds of capability, one gateway host

| | **Skills** | **MCP tools** |
|---|---|---|
| What | Procedures, conventions and worked sequences (SKILL.md), packaged in Claude Code plugins | Callable operations on services the agent can't or shouldn't reach directly |
| Source | Plugin marketplaces (git), synced hourly | Upstream MCP servers behind one aggregator |
| Served by | Plugin catalogue (an MCP server) | MCP Jungle |
| Default for new capability | **Yes** — a skill driving a well-known CLI | Only for the five cases below |

Both are reached through **one MCP endpoint**: the catalogue is itself an upstream of the aggregator.

### Plugin catalogue: one index for skills and tools

The catalogue replaced the OpenViking skill server of v3–v4 on 2026-10-10.

- **Ingests plugin marketplaces**, not loose documents. Six marketplaces (~275 plugins as of 2026-10-27) are cloned and re-synced hourly in-process. A plugin may nest skills, commands, agents and MCP server declarations at any depth; all of them become records (~3,650).
- **Hybrid search** — BM25 keyword ranking plus `bge-m3` embeddings, local first with an identical hosted model as fallback. No LLM summarisation, so the plane costs effectively nothing to run.
- **Search → read.** `search` returns ranked ids. `read` returns one file; supporting files are read by their own id. Nothing is installed on the client.
- **Tools are records too.** `search` returns a separate short `tools` list, each with the exact form to call it; `read` on a tool returns its input schema. One question — "how is X done here?" — returns both the procedure and the tool.
- **Skill → tool dependencies are tracked.** Each skill record lists the tools it references, and an audit finds skills that call tools which no longer exist.
- **Health is checked against the source** (the clones and manifests), not the index's own bookkeeping.

### Skills first, MCP sparingly

The default for a new capability is a skill that assumes a well-known CLI is installed (`gh`, `aws`, `rclone`, `wrangler`, `vercel`, `hf`, `modal` …). Agents already know these tools; the skill adds the local conventions; credentials come from a secrets manager at run time.

An MCP server stays, or is added, only when:

1. **the client can't run a shell** (hosted chat clients);
2. **the service lives on the LAN or a host, or keeps a session** (home automation, a label printer, host control, a messaging session);
3. **the credential must not sit on the client**;
4. **it is one of the operator's own services with no CLI** (catalogue, memory, notebook, repository index, inventory); or
5. **it shapes a large or awkward response**, or wraps a complicated multi-step operation.

When a skill and an MCP server both cover an operation, **one route wins** and the other is excluded or deregistered.

### Context: small native list, long tail on demand

Deferred tool loading hides schemas, not names. The broad personal namespace (~830 tools) would cost ~20,000 tokens of names per session (measured). Clients instead connect to a **core group** of ~70 natively listed tools (~1,400 tokens, measured): the catalogue and toolbox meta-tools, personal memory, two host-control tools, and every tool used in five or more sessions. Everything else is called through the toolbox's `call_tool`, with the name and schema supplied by the catalogue. A scan of 1,721 sessions found the top 150 tools cover 92.5% of tool uses.

Three controls stay distinct:

1. **Namespace membership controls reachability** — the broad personal namespace is the permission boundary.
2. **The core group controls which names are preloaded.**
3. **The catalogue controls what enters context** — one skill, one schema, on demand.

![The delta against third-party tools](diagrams/v5/2-skills-gap.png)

### One connection protocol for every harness

1. **One server, one credential.** A harness connects to the gateway only; tailnet membership is the credential.
2. **One group, chosen for context cost** — the ~70-tool core group for harnesses that defer schemas; the four-tool toolbox group for harnesses that load every schema eagerly.
3. **The catalogue is the index.** Skills are searched and read, never installed.

Claude Code, Codex and OpenCode are all configured from this one protocol; the context cost is server-side, so it is the same in each.

### Hosted clients: OAuth portal, narrow groups

Hosted chat clients (ChatGPT, claude.ai) can neither join the mesh nor send a custom header. They reach the gateway through a **Cloudflare MCP portal** doing OAuth with dynamic client registration in front of identity-provider login. Portals are only ever pointed at narrow, purpose-built groups (home automation, inventory, chores, a shared household knowledge store, the podcast pipeline), never at groups containing host control or router tools. A second portal with a stricter identity policy carries the operator's private upstreams.

### Personal memory

Semantic personal memory is a gateway upstream: Qdrant with the same `bge-m3` embeddings, one container per user, namespaces as the unit of organisation. A restricted second instance serves a shared household store from the same database, confined to an allowlist of namespaces.

### File staging

MinIO on the gateway host (since v2): S3 API, presigned URLs for clients without filesystem access, lifecycle rules that prune staged artifacts. Since v5 it is reached through a CLI-backed skill rather than an object-storage MCP server. An agent harness now also runs **on the gateway host**, where files are already local to the tools; staging remains for laptop files.

### Networking — mesh backbone, tunnel for third-party ingress

**Every machine the operator owns is on the tailnet, and that is the default path between them.** Both ends are already mutually authenticated by WireGuard keys, so no bearer token is pasted into client configs, nothing is rotated by hand, revocation is per device, and local traffic never leaves the building. A DNS name for an owned service is an unproxied A record pointing at the overlay IP.

Because the client uses the same overlay address from everywhere, the split-horizon DNS "anti-hairpin" workaround documented in v2 is no longer needed — there is no second address to hairpin to.

**Public tunnel ingress is retained deliberately.** A third-party MCP client — a hosted-agent connector, anything in a browser sandbox — cannot join the mesh, and typically **cannot send custom authentication headers either**: the connector UI takes a URL and expects the endpoint to authenticate the caller itself. For that class of client a mesh-only endpoint is both unreachable and unauthenticatable, so going mesh-only would foreclose those integrations silently.

This has a consequence for how the public endpoint is secured: a service token is the wrong instrument, because sending it is precisely what the client cannot do. Public ingress needs auth the client can complete unaided — an identity-provider login it can render, or OAuth on the MCP server itself, as the MCP spec expects of a remote server.

> Mesh is the backbone and the default for everything you own. The tunnel is the ingress for clients that can be neither on the mesh nor trusted to send a header.

### LAN device integration

Lightweight MCP servers run directly on local LAN devices:

- **Home Assistant** (home automation)
- **NAS** (network storage)
- **OPNsense** (firewall/router)
- **SBC Aggregator** — a dedicated single-board computer that aggregates signals from other SBCs (RPi 1, RPi 2, etc.)

These device-level MCPs feed into a **LAN Aggregator/Gateway**, which connects upward into the VM aggregator. Devices expose only their own tools; the aggregator composes them into a unified interface.

### Federated remote-site gateways

v4 extends the same composition pattern across geography. A small, independently administered site runs one MCP gateway close to its devices. The primary gateway registers the entire site gateway as a single upstream, so one cross-site connection carries the remote site's control surface and the remote gateway fans out locally.

Using **Burlington, Vermont** as a pseudonym for the deployed U.S. site, an illustrative Home Assistant call is:

```text
operator → primary MCP gateway → remote-site upstream
         → Burlington MCP gateway → Home Assistant MCP server → device
```

The deployed site gateway runs on an Orange Pi and currently fronts Home Assistant, host-control and label-printer tools. It remains directly usable on its own LAN; federation adds global reach without making local operation depend on the primary site.

The outer gateway preserves the remote gateway's own tool prefix, producing names such as `burlington__home-assistant__HassTurnOff`. The double prefix is a safety property, not cosmetic namespacing: the primary gateway also has its own `home-assistant__*`, `box-control__*` and printer tools, so the site of effect must remain visible at selection and invocation time.

Only the gateway-to-gateway hop crosses the wide-area link. This reduces configuration at the primary site, retains the remote site's internal grouping, and avoids multiple routes to the same consequential tool. It is mainly an availability and administrative-boundary pattern; measured transatlantic latency is well below the MCP initialization timeout and is not the architectural justification.

#### The deployed path and the tailnet variant

The current deployment reaches the remote gateway through a **Cloudflare Tunnel protected by an Access service token**. The Orange Pi also exposes the gateway on its tailnet address, but the primary gateway does not presently use that path because MagicDNS resolution from its container is unreliable and a changing tailnet IP would fail less clearly than an expired Access token.

For two owned machines, a direct tailnet path remains the preferred generic variant when name resolution, stable addressing and ACLs are dependable. In that design the flow is authenticated by device identity and restricted by tailnet policy. Merely joining both machines to a default-allow tailnet should not be mistaken for application-level authorization.

#### Security boundary and limits

This deployment is optimized for one operator who accepts a large personal trust domain. A tailnet member or holder of the relevant service token may reach physical-control and, in some cases, host-root tools across sites. That is suitable here as a conscious personal trade-off; it is **not a generally viable security baseline**.

A multi-user, organizational or higher-consequence deployment should add, at minimum:

- least-privilege namespaces that exclude shell, router and unrelated site controls;
- identity-aware authorization at each gateway, rather than treating network presence alone as sufficient;
- restrictive tailnet ACLs or grants between named workloads and ports;
- per-site and per-principal credentials with rotation and revocation;
- auditable tool calls and approval gates for destructive or physical actions; and
- an explicit policy for which prompts, resources and tools may traverse gateway boundaries.

## Open problems

### Hosted clients are unreliable

The ChatGPT connection through the OAuth portal fails more often than it works. Public reports put the fault on the platform side ("OAuth state not found" on callback; intermittent "does not implement OAuth" with no request reaching the server). claude.ai has a long-open token-exchange bug, and its static-header option is a gradual-rollout beta. Moving the gateway to the cloud would not change this.

### No UI

There is nowhere to log in and see when the catalogue last synced, which skills it exposes, or which upstreams are healthy. All of it is reachable only through MCP tools.

### The skills gap in third-party tools

A survey on 2026-10-27 (~20 MCP gateways, ~12 skills registries, ~12 chat UIs, ~20 integration-first SaaS products) found two product categories, and this stack is a third shape:

| Capability | This stack | Best third-party equivalent found |
|---|---|---|
| Ingests plugin marketplaces | Yes, hourly from git | [LiteLLM Skills Gateway](https://docs.litellm.ai/docs/skills_gateway) re-serves `marketplace.json` for installation; [Obot](https://github.com/obot-platform/obot) syncs git repos of SKILL.md folders |
| Search across thousands of skills | Hybrid, ~3,650 records | Small single-purpose servers only; the MCP Skills extension (SEP-2640) defines enumeration, not search |
| Delivery | Read on demand over MCP, any client | Install or upload, capped well below this scale in hosted clients; [Archestra](https://github.com/archestra-ai/archestra) serves skills over MCP in beta |
| Skills and tools in one index | Yes | None — aggregators index tools, registries index skills |
| Skill → tool dependency tracking | Yes | None |
| Ops UI | **No** | Obot, LiteLLM, [MCPHub](https://github.com/samanhappy/mcphub), MCP Jungle's early dashboard |
| Turnkey hosted-client OAuth | Via portal, unreliable | Many offer it; reliability is platform-limited for all |

The field is ahead only on a UI and on OAuth that does not work reliably anyway; everything distinctive is in the skills plane. Directions under evaluation: a self-hosted chat UI that connects with a static header ([LibreChat](https://github.com/LibreChat-AI/LibreChat), [Open WebUI](https://github.com/open-webui/open-webui)); a small ops dashboard; serving the MCP Skills extension alongside search; a time-boxed platform trial. Full detail in the [v5 snapshot](iterations/v5-2026-10-27.md).

## Design rationale

### Client portability

Centralising skills and tools on a network host rather than on any client means the capability surface is available to any compliant client without per-client installation. A new harness gets one server entry and one rule: search the catalogue first.

### Location flexibility

One overlay address reaches the same gateway from the LAN, from a café, or from a phone — no VPN juggling, no port forwarding, no split-horizon DNS.

### Paying for breadth only when it is used

A wide namespace is not a wide prompt. Reachability is set by the namespace, preloaded names by the core group, and everything else enters context one search result, one skill and one schema at a time. The progression for a request is **search → one skill → one tool schema → one call → one result**.

### Fewer moving parts per capability

Skills over CLIs replaced a dozen MCP servers in v5. Each retired server is one less process to run, upgrade and debug, and one less route for the agent to choose between.

### Single-user trust domain

This deployment serves one primary operator, who accepts a large personal trust domain (see the security limits under federation above). Narrower groups exist to create separate auth surfaces for other people and hosted clients, not to organise tools.

## Component map

| Role | Implementation | Notes |
|---|---|---|
| MCP aggregation | [MCP Jungle](https://github.com/mcpjungle/mcpjungle) | One endpoint, per-upstream namespacing, groups as permission boundaries. |
| Skills and tool index | Plugin catalogue (custom MCP server) | Hourly git sync of plugin marketplaces; hybrid BM25 + `bge-m3`; skills and tools in one search. Replaced OpenViking 2026-10-10. |
| Deferred tool calls | Toolbox meta-MCP | list servers / list tools / describe / call; the long tail behind the core group. |
| Embeddings | `bge-m3` (local Ollama, hosted fallback) | Shared by the catalogue and personal memory. |
| Personal memory | Custom MCP server on Qdrant | One container per user; a namespace-restricted household instance. |
| Overlay mesh (backbone) | Tailscale | Default path and credential between owned machines. |
| Public ingress | Cloudflare Tunnel + Access | For clients that can join neither the mesh nor send headers. |
| Hosted-client auth | Cloudflare MCP portals | OAuth + DCR in front of identity-provider login; narrow groups only. |
| Secrets | Hosted secrets manager | Injected at run time; nothing in dotfiles or configs. |
| File staging | MinIO | Presigned URLs, lifecycle policies; via a skill since v5. |
| Device tier | Home Assistant, OPNsense, NAS, SBCs | Narrow, device-local tool sets. |
| Remote-site tier | MCP Jungle on an Orange Pi | One site endpoint; local fan-out; origin-preserving double prefixes. |
| Clients | Claude Code, Codex, OpenCode; ChatGPT and claude.ai via portal | One connection protocol for every harness. |

## Iterations

Dated snapshots of earlier versions of this architecture live in [`iterations/`](iterations/). See that folder's README for the index.

## Diagrams

Diagrams are kept under [`diagrams/`](diagrams/), versioned in step with the iterations. v4 and v5 diagrams include editable Typst source alongside rendered PNGs:

- `diagrams/v5/1-one-index.typ` / `.png` — sources, gateway host (catalogue, aggregator, memory, staging) and clients
- `diagrams/v5/2-skills-gap.typ` / `.png` — MCP aggregators vs skills registries vs this stack
- `diagrams/v4/1-federated-sites.typ` / `.png` — primary-to-remote gateway federation, local fan-out and trust warning
- `diagrams/v4/2-context-efficiency.typ` / `.png` — super-namespace, overlapping auth surface, toolbox and OpenViking
- `diagrams/v3/` — mesh backbone, tunnel ingress, skill server alongside the aggregator
- `diagrams/v2/` — tunnel-and-mesh-as-peers model, with the split-horizon anti-hairpin annotation
- `diagrams/v1/` — earlier two-tier model with workstation-local aggregator and HTTP staging service

v1–v3 diagrams were generated with **Nano Banana 2** (`fal-ai/nano-banana-2`) via Fal AI. v4–v5 diagrams are reproducible Typst sources rendered with Typst 0.14.

## Architecture as code

The versioned architecture model under [`architecture/`](architecture/) is still at **v4** ([`architecture/v4/model.yaml`](architecture/v4/model.yaml) and its Mermaid views). It describes the federation, namespace and security model, which v5 leaves unchanged; its OpenViking components are superseded by the plugin catalogue described above.
