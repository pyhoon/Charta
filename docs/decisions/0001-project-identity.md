# ADR 0001 — Project identity: Charta for B4X

- Status: accepted for the name; package identity provisional
- Date: 2026-12-10

## Context

Repot needs charts, but its architecture forbids a plugin system and requires a
headless, deterministic, platform-independent core. A chart engine inside Repot
would re-open the scope-creep risk already documented in `PLAN.md`, and would
still have to solve vector output, explicit DPI and cross-platform rendering.

The alternative is a standalone library that:

- does not depend on Repot (Repot may optionally consume its output),
- compiles on B4J and B4A from one source,
- can render headless on a B4J server,
- produces deterministic output suitable for golden tests, and
- is MIT-licensed with no LGPL or donationware in the core.

A name was needed before any files were created exactly once.

## Name decision

The library is named **Charta** (Latin: paper, sheet, charter). It reads as
"chart", evokes print, matches the plain-word naming of Repot, and does not use
the `x…` prefix already occupied by Klaus's `xChart`, `xGraph` and `xGantt`.

The published identity is qualified as **Charta for B4X**:

| Artefact | Value |
|----------|-------|
| Repository folder | `C:\Projects\Charta` (sibling of `Repot`) |
| Library package | `Charta.b4xlib` |
| Module prefix | `Charta*` (for example `ChartaChart`, `ChartaScene`) |
| Forum/README title | "Charta for B4X" |
| Git repository (when created) | `charta-b4x` |

Module names are prefixed because B4X compiles all library modules into one
project namespace; a generic module such as `Charts` would risk collisions.

## Collision check (2026-12-10)

GitHub, npm, PyPI, NuGet and the B4X forum were searched.

- **B4X:** no library named Charta. The name is unique inside the IDE and the
  forum.
- **Outside B4X:** Charta is used by several unrelated products, including
  `getcharta.ai` (programmatic chart API), `@charta/mcp` (SVG/PNG chart
  server), PyPI `charta` (realtime dashboards), Go `charta` (interactive
  charts), NuGet `Charta` (PDF generation) and Charta Health.

Consequences:

1. The bare name must never be presented as a global, cross-ecosystem brand.
   All public text says "Charta for B4X" or "Charta (B4X)".
2. The repository name `charta-b4x` disambiguates search results.
3. The collision is tolerable for a B4X-targeted MIT library, where discovery
   happens on the B4X forum, but it is a reason to revisit the name if Charta
   is ever published beyond B4X.

## Alternatives considered

| Name | Why rejected |
|------|--------------|
| `Charts` | Generic, collision magnet, unsafe as a B4X module name |
| `B4XCharts` | Implies an official Anywhere Software library |
| `xCharts` | Encroaches on the established `x…` family |
| `ChartaCharts` | Redundant |
| `Octavo` | Preferred fallback if a rename is needed; less obviously about charts |
| `Inkline` | Second fallback; two-word compound |
| `Quire`, `Deckle` | Print terms, but weaker domain signal |

Rename cost is low until the first public release. If the project later targets
users outside B4X, move to `Octavo` or `Inkline` rather than fighting the
existing Charta products.

## Consequences

- Repot has **no reference** to Charta. The dependency, if any, points from a
  Charta adapter to Repot's public types, never the reverse.
- The core package is MIT. Optional adapters that touch LGPL components
  (JFreeChart, Pygal) or JavaFX (GPLv2+CE) are documented separately and are
  never linked into `Charta.b4xlib`.
- The copyright holder line in `LICENSE` is provisional ("Charta
  contributors") and must be replaced with the real holder before the first
  public release.
