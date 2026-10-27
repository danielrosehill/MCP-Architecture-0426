#set page(width: 16in, height: 9in, margin: 0.42in, fill: rgb("#082a50"))
#set text(font: "DejaVu Sans", fill: white, size: 14pt)

#let box(title, body, accent: rgb("#52c7ff"), height: auto) = block(
  width: 100%, height: height, fill: rgb("#0d3a68"), stroke: 1.4pt + accent,
  radius: 7pt, inset: 14pt,
  [#text(size: 17pt, weight: "bold", fill: accent)[#title] #v(7pt) #body],
)
#let pill(body) = block(width: 100%, fill: rgb("#145083"), radius: 4pt, inset: 8pt, body)
#let arrow = align(center + horizon)[#text(size: 24pt, fill: rgb("#9be0ff"))[→]]

#align(center)[
  #text(size: 27pt, weight: "bold")[v5 · Skills first, one index, one connection]
  #linebreak()
  #text(size: 12pt, fill: rgb("#b9ddf5"))[Every harness pays for one search and the one file it needs — not for 3,650 skills or ≈830 tools]
]
#v(12pt)

#grid(columns: (1fr, .3in, 1.25fr, .3in, 1fr), column-gutter: 8pt,
  box("SOURCES", [
    #pill([#text(weight: "bold")[Plugin marketplaces (git)] #linebreak() #text(size: 12pt)[6 marketplaces · ≈275 plugins · skills, commands, agents, MCP declarations at any depth]])
    #v(8pt)
    #pill([#text(weight: "bold")[MCP upstreams] #linebreak() #text(size: 12pt)[Kept only for: no-shell clients, LAN / host / session, credential off-client, own services, response shaping]])
    #v(8pt)
    #pill([#text(weight: "bold")[CLIs on the machine] #linebreak() #text(size: 12pt)[gh · aws · rclone · wrangler · hf … driven by skills; keys from a secrets manager]])
  ], accent: rgb("#f8cb62"), height: 5.6in),
  arrow,
  box("GATEWAY HOST", [
    #pill([#text(weight: "bold")[Plugin catalogue] #linebreak() #text(size: 12pt)[Hourly git sync · hybrid BM25 + bge-m3 · ≈3,650 records · health checked against the clones]])
    #v(6pt)
    #pill([#text(weight: "bold")[search → read] #linebreak() #text(size: 12pt)[`results`: skills, plugins, agents · `tools`: gateway tools with call form · `read` a tool → its schema]])
    #v(6pt)
    #pill([#text(weight: "bold")[MCP Jungle aggregator] #linebreak() #text(size: 12pt)[Broad personal namespace = permission boundary · core group ≈70 native tools (≈1.4k tokens) · toolbox `call_tool` for the long tail]])
    #v(6pt)
    #pill([#text(weight: "bold")[Personal memory · notebook · staging] #linebreak() #text(size: 12pt)[Qdrant + bge-m3 per user · MinIO presigned URLs via a skill]])
  ], accent: rgb("#8ee6b0"), height: 5.6in),
  arrow,
  box("CLIENTS", [
    #pill([#text(weight: "bold")[Shell harnesses] #linebreak() #text(size: 12pt)[Claude Code · Codex · OpenCode — one server, tailnet identity, one group by context cost]])
    #v(8pt)
    #pill([#text(weight: "bold")[Hosted chat] #linebreak() #text(size: 12pt)[ChatGPT · claude.ai via OAuth portal → narrow groups only]])
    #v(4pt)
    #text(size: 12pt, fill: rgb("#ff9f8a"))[⚠ unreliable: OAuth fails platform-side]
    #v(8pt)
    #pill([#text(weight: "bold")[Federated site gateway] #linebreak() #text(size: 12pt)[unchanged from v4]])
  ], accent: rgb("#c5a7ff"), height: 5.6in),
)

#v(8pt)
#align(center)[#text(size: 11pt, fill: rgb("#b9ddf5"))[Open in v5: no UI for sync state, catalogue contents or upstream health · hosted-client reliability]]
