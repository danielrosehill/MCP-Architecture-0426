#set page(width: 16in, height: 9in, margin: 0.42in, fill: rgb("#082a50"))
#set text(font: "DejaVu Sans", fill: white, size: 14pt)

#let box(title, body, accent: rgb("#52c7ff"), height: auto) = block(
  width: 100%, height: height, fill: rgb("#0d3a68"), stroke: 1.4pt + accent,
  radius: 7pt, inset: 14pt,
  [#text(size: 18pt, weight: "bold", fill: accent)[#title] #v(7pt) #body],
)
#let pill(body) = block(width: 100%, fill: rgb("#145083"), radius: 4pt, inset: 8pt, body)
#let yes = text(fill: rgb("#8ee6b0"), weight: "bold")[✓]
#let no = text(fill: rgb("#ff9f8a"), weight: "bold")[✗]
#let part = text(fill: rgb("#f8cb62"), weight: "bold")[◐]

#align(center)[
  #text(size: 27pt, weight: "bold")[The skills gap: two product categories, and a third shape]
  #linebreak()
  #text(size: 12pt, fill: rgb("#b9ddf5"))[Survey of ≈20 MCP gateways, ≈12 skills registries, ≈12 chat UIs and ≈20 integration-first SaaS products · 2026-10-27]
]
#v(12pt)

#grid(columns: (1fr, 1fr, 1fr), column-gutter: 14pt,
  box("MCP AGGREGATORS", [
    #text(size: 12pt, fill: rgb("#b9ddf5"))[MCPHub · MetaMCP · ContextForge · MCP Jungle · Docker · Unla · Strata …]
    #v(8pt)
    #pill([#yes Federate many MCP servers])
    #pill([#part Tool search (some)])
    #pill([#yes Admin UI, OAuth])
    #pill([#no No notion of skills])
  ], accent: rgb("#52c7ff"), height: 5.4in),
  box("SKILLS REGISTRIES", [
    #text(size: 12pt, fill: rgb("#b9ddf5"))[Obot · LiteLLM Skills Gateway · Archestra (beta) · hosted-client skill uploads]
    #v(8pt)
    #pill([#yes Store SKILL.md, some sync from git])
    #pill([#yes Admin UI, access control])
    #pill([#no Deliver by install or upload — capped far below thousands])
    #pill([#no No skill search at scale])
  ], accent: rgb("#f8cb62"), height: 5.4in),
  box("THIS STACK", [
    #text(size: 12pt, fill: rgb("#b9ddf5"))[MCP Jungle + plugin catalogue]
    #v(8pt)
    #pill([#yes One index: skills #emph[and] tools, with call forms])
    #pill([#yes Hybrid search over ≈3,650 records; read on demand over MCP])
    #pill([#yes Plugin marketplaces as the unit; skill→tool drift audit])
    #pill([#no No UI · #part hosted-client OAuth unreliable (as for everyone)])
  ], accent: rgb("#8ee6b0"), height: 5.4in),
)

#v(10pt)
#align(center)[#text(size: 13pt, fill: rgb("#b9ddf5"))[Replacing the stack means rebuilding the skills plane on someone else's platform. Closing the gap the other way means building one dashboard.]]
