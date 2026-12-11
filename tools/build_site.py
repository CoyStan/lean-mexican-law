# Deterministically builds docs/index.html (GitHub Pages ready) from tools/site_data_core.py.
# Stdlib only, zero mock data; all Lean assertions and data derivations live in site_data_core.py.
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from site_data_core import *  # noqa: F401,F403

CSS = r"""
:root {
  color-scheme: light;
  --paper: #FAF9F5; --surface: #F5F4ED; --white: #FFFFFF;
  --line: #E8E6DC; --line-2: #D1CFC5;
  --ink: #141413; --body: #30302E; --muted: #6B6A64; --faint: #87867F;
  --rose: #C96A76; --rose-2: #D9778A; --rose-ink: #A24857;
  --sage: #788C5D; --sage-2: #8AA16D; --sage-ink: #55683D; --prop: #2B5B84;
  --blue: #5B8AB8; --blue-2: #6A9BCC; --blue-ink: #3D6A96;
  --ochre: #C89446; --ochre-2: #D4A359; --stone: #C8C5BA;
  --serif: "Newsreader", "Source Serif 4", Georgia, "Times New Roman", serif;
  --sans: "Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  --dossier: #F1ECE1; --dossier-line: #CFC6B1; --dossier-rule: #B9AF98;
  --gutter: 32px; --page: 1200px;
  /* --rail: width of the fixed index on wide screens; --bar: height of the sticky index bar below them;
     --vw: the width left for the reading column */
  --rail: 0px; --bar: 53px; --vw: 100vw; --hero-text: 0px;
}
* { box-sizing: border-box; }
html { scroll-behavior: smooth; -webkit-text-size-adjust: 100%; }
body {
  margin: 0; background: var(--paper); color: var(--body);
  font-family: var(--serif); font-size: 18px; line-height: 1.5;
  font-variant-numeric: lining-nums; font-optical-sizing: auto;
  -webkit-font-smoothing: antialiased; text-rendering: optimizeLegibility;
}
h1, h2, h3, h4, p, dl, dd, blockquote, figure { margin: 0; }
h1, h2, h3, h4 { font-family: var(--serif); font-weight: 400; color: var(--ink); text-wrap: balance; }
strong { font-weight: 500; color: var(--ink); }
.shell { max-width: var(--page); margin: 0 auto; padding: 0 var(--gutter); }
:focus-visible { outline: 2px solid var(--blue); outline-offset: 3px; border-radius: 4px; }

/* pills */
.pill {
  display: inline-flex; align-items: center; gap: 7px; height: 34px; padding: 0 14px;
  border-radius: 10px; background: var(--surface); border: 1px solid var(--line);
  font: 500 13.5px/1 var(--sans); color: var(--body); letter-spacing: -.003em;
  text-decoration: none; cursor: pointer; white-space: nowrap;
  transition: background-color .16s, border-color .16s, color .16s;
}
.pill:hover { background: #EFEDE3; border-color: var(--line-2); color: var(--ink); }
.pill[aria-pressed="true"] { background: var(--ink); border-color: var(--ink); color: var(--paper); }
.pills { display: flex; flex-wrap: wrap; gap: 8px; }
/* the one link that leaves the numbered findings for the special dossier */
.pill.special { background: var(--dossier); border-color: var(--dossier-line); color: var(--ink); }
.pill.special::before { content: ""; flex: none; width: 7px; height: 7px; border-radius: 2px; background: var(--ochre); transform: rotate(45deg); }
.pill.special:hover { background: #E9E2D2; border-color: var(--dossier-rule); }
[hidden] { display: none !important; }

/* two-way switches */
.seg {
  display: inline-flex; flex-wrap: wrap; gap: 3px; padding: 3px; border-radius: 12px;
  background: var(--surface); border: 1px solid var(--line);
}
.seg button {
  all: unset; box-sizing: border-box; flex: 1 1 auto; cursor: pointer; height: 30px; padding: 0 13px; border-radius: 9px;
  font: 500 13.5px/30px var(--sans); letter-spacing: -.003em; color: var(--muted); white-space: nowrap; text-align: center;
  transition: background-color .16s, color .16s;
}
.seg button:hover { color: var(--ink); }
.seg button[aria-pressed="true"] { background: var(--ink); color: var(--paper); }
.seg button:focus-visible { outline: 2px solid var(--blue); outline-offset: 2px; }
.preset-row { margin-top: 18px; }

/* nav */
.nav { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 10px 16px; min-height: 68px; padding-block: 14px; }
.nav-go { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 20px; }
.nav-go .pill { height: 32px; padding: 0 12px; font-size: 12.5px; }
.nav-link { font: 500 13px/1 var(--sans); color: var(--muted); text-decoration: none; transition: color .16s; }
.nav-link:hover { color: var(--ink); }
.wordmark { font: 600 16.5px/1 var(--sans); letter-spacing: -.012em; color: var(--ink); text-decoration: none; }
.wordmark i { font-style: normal; color: var(--faint); font-weight: 500; }

/* hero */
.hero {
  display: grid; align-items: center;
  grid-template-columns: minmax(0, 1fr) calc(max(min(var(--vw), var(--page)) * 0.39, var(--hero-text)) + max(0px, (var(--vw) - var(--page)) / 2));
  min-height: clamp(430px, 43vw, 570px); overflow-x: clip;
}
.hero-art { position: relative; align-self: stretch; min-width: 0; }
.hero-plot { position: absolute; inset: 0; }
.hero-plot svg { position: absolute; inset: 0; width: 100%; height: 100%; display: block; overflow: visible; }
.hero-art figcaption {
  position: absolute; left: var(--gutter); top: 22px; max-width: 250px;
  font: 400 12.5px/1.45 var(--sans); color: var(--muted);
}
.hero-text {
  padding: 20px max(var(--gutter), calc((var(--vw) - var(--page)) / 2 + var(--gutter))) 20px 44px;
}
h1 { font-size: clamp(30px, 2.75vw, 40px); line-height: 1.14; letter-spacing: -.014em; margin-bottom: 22px; }
.hero-text p { font-size: clamp(16.5px, 1.4vw, 18.5px); line-height: 1.5; color: var(--body); }
.hero-text p + p { margin-top: 14px; }
.hero-text .pills { margin-top: 26px; }

/* headline numbers */
.strip {
  display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 0 28px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.strip > div { padding: 20px 0 21px; }
.strip .n { font: 400 36px/1.05 var(--serif); color: var(--ink); letter-spacing: -.012em; white-space: nowrap; }
.strip .l { font: 400 13.5px/1.4 var(--sans); color: var(--muted); margin-top: 8px; max-width: 25ch; }

/* sections */
.finding { padding-top: 128px; scroll-margin-top: calc(var(--bar) - 64px); }
.head { max-width: 700px; margin: 0 auto 44px; }
.kicker { font-size: 26px; line-height: 1.25; color: var(--faint); }
h2 { font-size: 26px; line-height: 1.25; letter-spacing: -.006em; }
.stand { margin-top: 22px; font-size: 19px; line-height: 1.5; color: var(--body); }
.stand a { color: var(--ink); text-decoration-color: var(--line-2); text-underline-offset: 3px; }
.head .pills { margin-top: 30px; }

/* cards */
.cards { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px; }
.card {
  display: flex; flex-direction: column; gap: 14px; padding: 28px 30px 24px;
  background: var(--white); border: 1px solid var(--line); border-radius: 14px;
  transition: border-color .18s, box-shadow .18s;
}
.card[hidden] { display: none; }
.card:hover { border-color: var(--line-2); box-shadow: 0 14px 30px -24px rgba(20, 20, 19, .28); }
.card-top { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 10px; font: 500 12.5px/1 var(--sans); }
.tag { color: var(--rose-ink); }
.where-pill {
  padding: 5px 9px; border-radius: 7px; background: var(--surface); border: 1px solid var(--line);
  color: var(--body); font-weight: 500;
}
.count { margin-left: auto; color: var(--muted); font-weight: 400; }
.card h3, .card h4 { font-size: 22px; line-height: 1.26; letter-spacing: -.006em; }
.card-body { font-size: 16.5px; line-height: 1.52; }
.card blockquote {
  padding: 1px 0 1px 16px; border-left: 1px solid var(--rose-2);
  font-size: 16px; line-height: 1.5; font-style: italic; color: var(--body);
}
.card dl {
  margin-top: auto; padding-top: 16px; border-top: 1px solid var(--line);
  display: grid; gap: 7px; font: 400 13px/1.45 var(--sans);
}
.card dl div { display: grid; grid-template-columns: 96px minmax(0, 1fr); gap: 10px; }
.card dt { color: var(--muted); }
.card dd { color: var(--ink); }

/* abolished bodies, a compact block under the cards */
.also { margin-top: 104px; scroll-margin-top: calc(var(--bar) + 24px); }
.also .head { margin-bottom: 36px; }
.also .canvas { padding-block: 36px 32px; }
.minis { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 16px; margin-top: 28px; }
.mini { gap: 10px; padding: 20px 22px 20px; }
.mini h3 { font-size: 18px; line-height: 1.3; }
.mini blockquote { font-size: 15px; line-height: 1.48; }

/* abrogated laws still cited: a ledger under the abolished bodies */
.also-sub { margin-top: 88px; scroll-margin-top: calc(var(--bar) + 24px); }
.ledger { background: var(--white); border: 1px solid var(--line); border-radius: 14px; padding: 6px 26px 8px; }
.ledger table { width: 100%; border-collapse: collapse; font: 400 14.5px/1.4 var(--sans); color: var(--body); }
.ledger th, .ledger td { padding: 13px 16px 13px 0; text-align: left; vertical-align: baseline; border-bottom: 1px solid var(--line); }
.ledger tbody tr:last-child > * { border-bottom: 0; }
.ledger thead th { font: 500 12.5px/1.3 var(--sans); color: var(--muted); padding-block: 14px 11px; border-bottom-color: var(--line-2); }
.ledger tbody th { font: 400 17px/1.3 var(--serif); color: var(--ink); }
.ledger .num { text-align: right; padding-right: 0; padding-left: 16px; font-variant-numeric: tabular-nums lining-nums; white-space: nowrap; }
.ledger td.num b { font: 400 21px/1 var(--serif); color: var(--ink); letter-spacing: -.01em; }
.ledger td.opt { color: var(--muted); }
.ledger + .fig-note { margin-inline: auto; max-width: 700px; margin-top: 18px; }

/* what the kernel certifies and what it does not */
.alcance { padding-top: 128px; scroll-margin-top: calc(var(--bar) - 64px); }
.epi { background: var(--surface); border: 1px solid var(--line); border-radius: 14px; padding: 4px 30px 6px; }
.epi-head, .epi-row { display: grid; grid-template-columns: 168px minmax(0, 1fr) minmax(0, 1fr); gap: 0 32px; }
.epi-head { padding: 16px 0 12px; border-bottom: 1px solid var(--line-2); font: 500 12.5px/1.3 var(--sans); color: var(--muted); }
.epi-head .yes { color: var(--sage-ink); }
.epi-head .no { color: var(--rose-ink); }
.epi-row { padding: 20px 0 21px; }
.epi-row + .epi-row { border-top: 1px solid var(--line); }
.epi-row h3 { font-size: 19px; line-height: 1.3; }
.epi-row p { font-size: 16px; line-height: 1.5; padding-left: 15px; border-left: 1px solid var(--sage-2); }
.epi-row p.no { border-left-color: var(--rose-2); }
.epi-row i { color: var(--ink); }
.epi-l { display: none; font: 500 12.5px/1.3 var(--sans); font-style: normal; margin-bottom: 5px; }
.yes .epi-l { color: var(--sage-ink); }
.no .epi-l { color: var(--rose-ink); }
.alcance + footer .colophon { margin-top: 96px; }

/* graph-paper canvases */
.canvas { position: relative; padding: 44px 52px 40px; }
.canvas > .paper { position: absolute; inset: 0; width: 100%; height: 100%; pointer-events: none; }
.canvas > :not(.paper) { position: relative; }
.fig-title { font: 600 14px/1.4 var(--sans); color: var(--ink); letter-spacing: -.004em; }
.legend { display: flex; flex-wrap: wrap; gap: 6px 20px; margin-top: 10px; font: 400 13px/1.4 var(--sans); color: var(--muted); }
.legend span { display: inline-flex; align-items: center; gap: 8px; }
.dab { width: 13px; height: 9px; border-radius: 3px 4px 3px 5px; display: inline-block; flex: none; }
.dab.rose { background: var(--rose-2); } .dab.blue { background: var(--blue-2); }
.dab.sage { background: var(--sage-2); } .dab.stone { background: var(--stone); }
.dab.ochre { background: var(--ochre-2); }
.dash { width: 16px; height: 0; border-top: 1.5px dashed var(--muted); display: inline-block; flex: none; }
/* the proposal's swatch: its own class, since .prop is the proposal card */
.dash-prop { width: 26px; height: 0; border-top: 3px dashed var(--prop); display: inline-block; flex: none; }
.legend .prop-k { color: var(--prop); font-weight: 600; }
.fig-note { margin-top: 14px; font: 400 13px/1.5 var(--sans); color: var(--muted); max-width: 78ch; }

/* jornada */
.year-row { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 16px 28px; }
#chart, .plot { margin-top: 18px; }
#chart svg, .plot svg { display: block; width: 100%; overflow: visible; }
#chart text, .plot text, .hero-art text { font-family: var(--sans); paint-order: stroke; stroke: var(--paper); stroke-width: 5px; stroke-linejoin: round; }
.veil { transition: opacity .4s ease; }
.col-hit { cursor: pointer; }
.note { animation: note-in .38s ease both; }
@keyframes note-in { from { opacity: 0; } to { opacity: 1; } }
.callout { max-width: 700px; margin: 40px auto 0; font-size: 20px; line-height: 1.48; color: var(--body); }
.metrics {
  display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); margin-top: 48px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.metric { padding: 26px 30px 28px; border-left: 1px solid var(--line); }
.metric:first-child { border-left: 0; padding-left: 0; }
.metric:last-child { padding-right: 0; }
.metric .k { display: flex; align-items: center; gap: 9px; font: 500 13px/1.35 var(--sans); color: var(--muted); }
.metric .v { margin-top: 14px; font-size: 44px; line-height: 1.02; color: var(--ink); letter-spacing: -.018em; white-space: nowrap; }
.metric .v small { font: 400 14px/1 var(--sans); color: var(--muted); letter-spacing: 0; margin: 0 .5em; vertical-align: .5em; }
.metric .u { margin-top: 8px; font: 400 13px/1.4 var(--sans); color: var(--muted); }
.metric .d { margin-top: 14px; font-size: 16px; line-height: 1.5; }
.steps { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; margin-top: 18px; align-items: end; }
.steps button {
  all: unset; cursor: pointer; display: grid; gap: 6px; font: 400 12px/1.2 var(--sans); color: var(--muted);
  font-variant-numeric: tabular-nums;
}
.steps button:focus-visible { outline: 2px solid var(--blue); outline-offset: 3px; border-radius: 4px; }
.steps i { display: block; border-radius: 3px 4px 2px 3px; background: var(--ochre-2); opacity: .32; transition: opacity .3s; }
.steps [aria-current="true"] { color: var(--ink); font-weight: 500; }
.steps [aria-current="true"] i { opacity: 1; }

/* isr */
.readout {
  display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); margin-top: 48px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.readout > div { padding: 22px 24px 24px; border-left: 1px solid var(--line); }
.readout > div:first-child { border-left: 0; padding-left: 0; }
.readout .k { display: flex; align-items: center; gap: 9px; font: 500 13px/1.35 var(--sans); color: var(--muted); }
.readout .v { margin-top: 12px; font-size: 32px; line-height: 1.05; color: var(--ink); letter-spacing: -.014em; white-space: nowrap; }
.readout .u { margin-top: 8px; font: 400 13px/1.4 var(--sans); color: var(--muted); }
.aside {
  max-width: 700px; margin: 40px auto 0; padding: 1px 0 1px 18px; border-left: 1px solid var(--ochre-2);
  font-size: 16.5px; line-height: 1.52; color: var(--body);
}
.metrics.joined { margin-top: 0; border-top: 0; }
.metric .v.wrap { font-size: 34px; line-height: 1.14; white-space: normal; }
.metric .v.wrap small { vertical-align: .32em; }
.fig-title.sub { margin-top: 30px; }

/* pensiones: two switches in one row, and the eight bands as a ledger under the chart */
.seg-row { display: flex; flex-wrap: wrap; gap: 10px 14px; }
.seg-row .seg { flex: 0 1 auto; }
.dab.hatch { background: repeating-linear-gradient(135deg, var(--rose-2) 0 1.5px, #F3D8DB 1.5px 4.5px); }
.bands { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 8px; margin: 24px 0 0; padding: 0; list-style: none; }
.bands li { padding: 11px 13px 12px; border-radius: 10px; background: var(--paper); border: 1px solid var(--line); font: 400 12.5px/1.35 var(--sans); color: var(--muted); }
.bands b { display: block; font-weight: 600; color: var(--ink); }
.bands span { display: block; margin-top: 6px; font: 400 22px/1.1 var(--serif); letter-spacing: -.01em; color: var(--ink); }
.bands em { display: block; margin-top: 5px; font-style: normal; }
.bands .dead { background: repeating-linear-gradient(135deg, #F9ECED 0 6px, #F4DDE0 6px 12px); border-color: #E7C8CC; }
.bands .dead span { color: var(--muted); }
.bands .dead em { color: var(--rose-ink); font-weight: 500; }
.bands .land em, .bands .min em { color: var(--sage-ink); font-weight: 500; }
.readout .u { overflow-wrap: break-word; }
.aside a { color: var(--ink); text-decoration-color: var(--line-2); text-underline-offset: 3px; }

/* cff */
.cff { display: grid; grid-template-columns: minmax(0, 1.28fr) minmax(0, 1fr); gap: 56px; align-items: center; }
#waffle { margin-top: 22px; }
#waffle svg { display: block; overflow: visible; max-width: 100%; }
.tile { cursor: pointer; outline: none; }
.tile text { font-family: var(--serif); font-size: 13px; text-anchor: middle; pointer-events: none; }
.tile .ring { fill: none; stroke: var(--ink); stroke-width: 1.2; opacity: 0; transition: opacity .15s; }
.tile:hover .ring { opacity: .3; }
.tile:focus-visible .ring { opacity: .6; stroke: var(--blue); stroke-width: 2; }
.tile[aria-pressed="true"] .ring { opacity: 1; }
.inspect { min-height: 228px; }
.inspect .k { font: 500 13px/1.35 var(--sans); color: var(--muted); display: flex; align-items: center; gap: 9px; }
.inspect .s { margin-top: 12px; font-size: 26px; line-height: 1.22; color: var(--ink); letter-spacing: -.006em; text-wrap: balance; }
.inspect .v { margin-top: 18px; font-size: 38px; line-height: 1.05; color: var(--ink); letter-spacing: -.018em; }
.inspect .v small { font: 400 14px/1 var(--sans); color: var(--muted); letter-spacing: 0; margin-left: .45em; }
.inspect .d { margin-top: 12px; font: 400 14px/1.5 var(--sans); color: var(--muted); max-width: 40ch; }
.takeaways {
  display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); margin-top: 48px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.takeaways > div { padding: 28px 40px 30px 0; }
.takeaways > div + div { padding: 28px 0 30px 40px; border-left: 1px solid var(--line); }
.takeaways h3, .takeaways h4 { font-size: 22px; line-height: 1.26; }
.takeaways p { margin-top: 12px; font-size: 17px; line-height: 1.52; }

/* apartado especial: a tinted dossier band between double rules, outside the numbered findings */
.frontera {
  --line: #DDD6C6; --line-2: var(--dossier-line); --surface: #F8F5EC;
  margin-top: 136px; padding: 84px 0 112px; background: var(--dossier);
  border-top: 4px double var(--dossier-rule); border-bottom: 4px double var(--dossier-rule);
  scroll-margin-top: var(--bar);
}
.dossier-head { display: grid; grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr); gap: 36px 64px; align-items: center; }
.badge {
  display: inline-block; padding: 8px 14px; border-radius: 10px; background: var(--ink); color: var(--paper);
  font: 600 12.5px/1.3 var(--sans); letter-spacing: .045em; text-transform: uppercase;
}
.frontera h2 { margin-top: 24px; font-size: clamp(32px, 3.5vw, 46px); line-height: 1.1; letter-spacing: -.016em; }
.dossier-intro { margin-top: 20px; max-width: 33em; font-size: 20px; line-height: 1.5; }
.stratum { padding: 16px 20px 18px; background: var(--paper); border: 1px solid var(--line-2); }
.stratum:first-child { border-radius: 14px 14px 0 0; }
.stratum:last-child { border-radius: 0 0 14px 14px; }
.stratum.mid { background: none; border-block: 0; border-style: dashed; padding-block: 13px 14px; }
.s-k { font: 600 12px/1.3 var(--sans); letter-spacing: .05em; text-transform: uppercase; color: var(--ink); }
.s-t { margin-top: 5px; font-size: 17.5px; line-height: 1.35; color: var(--ink); }
.stratum.mid .s-k, .stratum.mid .s-t { color: var(--muted); }
.stratum.pre { border-top: 0; background: var(--surface); }
.stratum.mid .s-t a { color: inherit; text-decoration-color: var(--line-2); text-underline-offset: 3px; }
.s-b { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 12px; }
.s-b .pill { height: 30px; padding: 0 10px; font-size: 12.5px; }
.bloque { margin-top: 88px; padding-top: 80px; border-top: 1px solid var(--line-2); scroll-margin-top: var(--bar); }
.bloque-tag {
  display: flex; align-items: center; gap: 10px; margin-bottom: 16px;
  font: 600 12.5px/1.3 var(--sans); letter-spacing: .045em; text-transform: uppercase; color: var(--muted);
}
.bloque-tag b {
  display: inline-grid; place-items: center; flex: none; width: 26px; height: 26px; border-radius: 8px;
  background: var(--ink); color: var(--paper); font-weight: 600; letter-spacing: 0;
}
.bloque h3 { font-size: 26px; line-height: 1.25; letter-spacing: -.006em; }
.frontera .canvas { background: var(--paper); border: 1px solid var(--line-2); border-radius: 16px; }
.frontera .canvas > .paper { border-radius: inherit; }
.frontera .cards { margin-top: 32px; }
.strip.trio { grid-template-columns: repeat(3, minmax(0, 1fr)); }
.strip.five { grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 0 24px; }
.strip.five .n { font-size: 34px; }
.strip.trio .l { max-width: 36ch; }
.readout.fine .v { font-size: 28px; }
.readout.tri { grid-template-columns: repeat(3, minmax(0, 1fr)); }
.readout.tri .u { max-width: 34ch; }
.nb { white-space: nowrap; }
.replays { margin-top: 26px; }
.replay { display: grid; gap: 0; margin: 2px 0 0; padding: 0; list-style: none; border-top: 1px solid var(--line); }
.replay li { display: grid; grid-template-columns: 13px minmax(0, 1fr); gap: 2px 12px; padding: 12px 0 13px; border-bottom: 1px solid var(--line); }
.replay .dab { margin-top: 5px; }
.replay b { font: 600 13px/1.4 var(--sans); color: var(--ink); }
.replay span { grid-column: 2; font-size: 16px; line-height: 1.45; color: var(--body); }
.replay .rose b { color: var(--rose-ink); } .replay .sage b { color: var(--sage-ink); }
.stratum.top { border-bottom: 0; background: var(--surface); }
.stratum.top + .stratum { border-radius: 0; }

/* bloque E: the four kernel-checked findings as tinted figures, then the fourteen cards */
.head.sub { margin: 72px auto 28px; }
.head.sub h4 { font-size: 22px; line-height: 1.26; letter-spacing: -.006em; }
.head.sub p { margin-top: 10px; font: 400 14px/1.5 var(--sans); color: var(--muted); }
.head.sub .pills { margin-top: 20px; }
.strip.trio + .head.sub { margin-top: 64px; }
.proofs { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px; }
.proof { display: flex; flex-direction: column; padding: 24px 26px 24px; border-radius: 16px; background: var(--pw); border: 1px solid var(--pl); }
.proof.blue { --pw: #E5EDF4; --pl: #C3D4E4; } .proof.rose { --pw: #F6E6E7; --pl: #E7C8CC; }
.proof.ochre { --pw: #F6ECD9; --pl: #E3D0A8; } .proof.sage { --pw: #E8EEDE; --pl: #CAD5B6; }
.proof-k { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 10px; font: 600 12px/1.3 var(--sans); letter-spacing: .05em; text-transform: uppercase; color: var(--ink); }
.proof-k em {
  margin-left: auto; padding: 5px 9px; border-radius: 7px; background: var(--paper); border: 1px solid var(--pl);
  font: 500 12.5px/1 var(--sans); letter-spacing: 0; text-transform: none; color: var(--body);
}
.proof h4 { margin-top: 14px; font-size: 22px; line-height: 1.26; letter-spacing: -.006em; }
.proof-fig {
  flex: 1; display: flex; flex-direction: column; margin-top: 18px; padding: 18px 18px 16px; border-radius: 12px;
  background: var(--paper); border: 1px solid var(--pl); font: 400 12.5px/1.4 var(--sans); color: var(--muted);
}
.proof-fig b { font-weight: 600; color: var(--ink); }
.proof-d { margin-top: 16px; font-size: 16px; line-height: 1.5; }
.pf-row + .pf-row { margin-top: 12px; }
.pf-l { margin-bottom: 6px; }
.pf-track { position: relative; height: 28px; border-radius: 7px; background: var(--surface); box-shadow: inset 0 0 0 1px var(--line); }
.pf-track i { position: absolute; left: 0; top: 0; bottom: 0; border-radius: 6px 7px 5px 7px; opacity: .82; }
.pf-track i.end { left: auto; right: 0; width: 5px; border-radius: 2px; opacity: 1; }
.pf-track span { position: absolute; left: 10px; top: 0; font: 600 13px/28px var(--sans); color: var(--ink); white-space: nowrap; }
.pf-track span.end { left: auto; right: 14px; }
.proof-fig .blue { background: var(--blue-2); } .proof-fig .rose { background: var(--rose-2); }
.proof-fig .sage { background: var(--sage-2); }
.pf-axis { display: flex; justify-content: space-between; gap: 8px; margin-top: 7px; font-size: 12px; line-height: 1.3; }
.pf-axis.tri { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); }
.pf-axis.tri span:nth-child(2) { text-align: center; } .pf-axis.tri span:nth-child(3) { text-align: right; }
.pf-seats { display: flex; align-items: flex-start; gap: 22px; margin-bottom: 16px; }
.pf-seats > div { width: min-content; }
.dots { display: flex; align-items: center; gap: 8px; }
.dots i { flex: none; width: 30px; height: 30px; border-radius: 50%; }
.dots.votes i.rose { box-shadow: 0 0 0 2px var(--paper), 0 0 0 3.5px var(--ink); margin-left: 3px; }
.dots.votes span { min-width: 0; margin-left: 8px; }
.brace { display: block; height: 7px; margin-top: 6px; border: 1.5px solid var(--faint); border-top: 0; border-radius: 0 0 6px 6px; }
.cap { margin-top: 6px; }
.pf-split { display: flex; height: 46px; border-radius: 7px; overflow: hidden; }
.pf-split span { display: grid; place-items: center; padding: 0 6px; text-align: center; font: 600 12.5px/1.2 var(--sans); color: var(--ink); }
.pf-split .ok { background: #C7D5B2; }
.pf-split .void { background: repeating-linear-gradient(135deg, #EBC2C8 0 6px, #F3D8DB 6px 12px); }
.pf-verdict { margin-top: auto; padding-top: 16px; font: 600 13px/1.4 var(--sans); color: var(--ink); }
.pf-verdict::before { content: ""; display: block; margin-bottom: 12px; border-top: 1px dashed var(--pl); }
/* bloque G: day lines, a fork of two outcomes and a paragraph map, in the same tinted figures */
.proof-fig .ochre { background: var(--ochre-2); }
.pf-track i.void, .pf-fork .void, .pf-block.void { background: repeating-linear-gradient(135deg, #EBC2C8 0 6px, #F3D8DB 6px 12px); }
.pf-track i.void { border-radius: 0; opacity: 1; }
.pf-track i.lag { border-radius: 6px 0 0 6px; background: none; opacity: 1; box-shadow: inset 0 0 0 1.5px var(--rose-2); }
.pf-track span.mid { left: auto; transform: translateX(-50%); }
.pf-ticks { position: relative; height: 16px; margin-top: 7px; font-size: 12px; line-height: 16px; }
.pf-ticks span { position: absolute; top: 0; transform: translateX(-50%); white-space: nowrap; }
.pf-ticks span:first-child { transform: none; } .pf-ticks span:last-child { transform: translateX(-100%); }
.pf-note { margin-top: 8px; font-size: 12px; line-height: 1.4; }
.pf-chips { display: flex; flex-wrap: wrap; gap: 6px; }
.pf-chips span { padding: 6px 10px; border-radius: 7px; background: #DCE6CE; font: 600 12.5px/1.2 var(--sans); color: var(--ink); white-space: nowrap; }
.pf-chips span::before { content: "✓"; margin-right: 6px; color: var(--sage-ink); }
.pf-fork { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 10px; margin-top: 12px; }
.pf-fork > div { padding: 11px 12px 12px; border-radius: 7px; color: var(--body); }
.pf-fork .ok, .pf-block.ok { background: #C7D5B2; }
.pf-fork b, .pf-fork strong { display: block; }
.pf-fork strong { margin-top: 6px; font: 600 15px/1.2 var(--sans); color: var(--ink); }
.pf-map { display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 8px 10px; align-items: center; }
.pf-from { font: 600 12.5px/1.3 var(--sans); color: var(--ink); white-space: nowrap; }
.pf-from i { margin-left: 8px; font-style: normal; font-size: 16px; color: var(--rose-ink); }
.pf-block { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; padding: 10px 12px 11px; border-radius: 7px; color: var(--body); }
.pf-block b { margin-right: 4px; }
.pf-block .fr { display: inline-flex; gap: 6px; }
.pf-block em { display: inline-grid; place-items: center; min-width: 24px; height: 22px; padding: 0 5px; border-radius: 5px; background: var(--paper); font: 600 12px/1 var(--sans); font-style: normal; color: var(--ink); }
.pf-block small { flex-basis: 100%; font-size: 12px; line-height: 1.35; }
.pf-block.void { box-shadow: inset 0 0 0 1.5px var(--rose-2); }
.frontera .cards.cpeum-cards { margin-top: 0; }
.card blockquote cite { display: block; margin-top: 4px; font: 500 12px/1.4 var(--sans); font-style: normal; color: var(--muted); }
.count.proved { display: inline-flex; align-items: center; gap: 7px; color: var(--sage-ink); font-weight: 500; }
.readout.quorum { margin-top: 0; }
.frontera + footer .colophon { margin-top: 0; padding-top: 40px; border-top: 0; }

/* propuestas de ley: sage for the one-answer corrections, dashed amber for the choices left to Congress;
   in the before/after chart the proposal is the one dashed blue line, apart from the green and rose of current law */
.toc .toc-prop { padding: 13px 8px 8px; border-radius: 12px; background: #EEF3E6; border: 1px solid #CAD5B6; }
.toc .toc-prop .toc-label { padding-left: 5px; color: var(--ink); }
.toc .toc-prop .toc-label::before { content: ""; flex: none; width: 7px; height: 7px; border-radius: 50%; background: var(--sage); transform: translateY(-1px); }
.toc .toc-prop ul { border-left-color: #CAD5B6; }
.toc .toc-prop li a { color: var(--body); }
.toc .toc-prop li a[aria-current] { border-left-color: var(--sage); color: var(--ink); }
.toc-strip a.pr:not(.on) { background: #E8EEDE; box-shadow: inset 0 0 0 1px #CAD5B6; color: var(--ink); }
.propuestas { --fix-bg: #F3F8F4; --fix-line: #CFDCC8; --fix-pill: #DCE6CE; --fix-ink: #3F5229; --alt-bg: #FBF5E8; --alt-line: #DCC48F; --alt-pill: #F1DFB9; --alt-ink: #6F4E17; }
.prop-key { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px; margin-top: 28px; }
.prop-key > div { position: relative; overflow: hidden; padding: 16px 20px 17px 26px; border-radius: 12px; font: 400 13.5px/1.5 var(--sans); color: var(--body); }
.prop-key b { display: block; margin-bottom: 4px; font-weight: 600; color: var(--ink); }
.prop-key .fix, .prop.fix { background: var(--fix-bg); border: 1px solid var(--fix-line); }
.prop-key .alt, .prop.alt { background: var(--alt-bg); border: 1px dashed var(--alt-line); }
.prop-key > div::before, .prop::before { content: ""; position: absolute; left: 0; top: 0; bottom: 0; width: 4px; background: var(--sage); }
.prop-key .alt::before, .prop.alt::before { background: repeating-linear-gradient(180deg, var(--ochre) 0 9px, transparent 9px 14px); }
.canvas.ba { margin-top: 44px; }
.readout.ba .v { font-size: 24px; }
.prop-dir { margin-top: 80px; }
.prop-dir h3 { font-size: 26px; line-height: 1.25; letter-spacing: -.006em; margin-bottom: 22px; }
.filter-row { display: grid; grid-template-columns: 148px minmax(0, 1fr); gap: 8px 16px; align-items: center; }
.filter-row + .filter-row { margin-top: 12px; }
.filter-k { font: 600 11px/1.4 var(--sans); letter-spacing: .07em; text-transform: uppercase; color: var(--muted); }
.prop-count { margin-top: 20px; font: 400 13px/1.4 var(--sans); color: var(--muted); }
.prop-groups { display: grid; gap: 48px; margin-top: 28px; }
.prop-group-head { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 8px 16px; padding-bottom: 12px; border-bottom: 1px solid var(--line-2); }
.prop-group-head h3 { font-size: 24px; line-height: 1.25; letter-spacing: -.006em; }
.prop-sum { display: flex; flex-wrap: wrap; gap: 8px; font: 500 12.5px/1 var(--sans); }
.prop-sum span, .tier-pill { padding: 6px 10px; border-radius: 7px; white-space: nowrap; }
.prop-sum .fix, .fix .tier-pill { background: var(--fix-pill); color: var(--fix-ink); }
.prop-sum .alt, .alt .tier-pill { background: var(--alt-pill); color: var(--alt-ink); }
.prop-list { display: grid; gap: 16px; margin-top: 18px; }
.prop { position: relative; overflow: hidden; display: flex; flex-direction: column; gap: 14px; padding: 24px 28px 22px 32px; border-radius: 14px; }
.prop-top { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 10px; font: 500 12.5px/1 var(--sans); }
.tier-pill { font-weight: 600; }
.alt .tier-pill { white-space: normal; line-height: 1.3; }
.sub-tag { color: var(--sage-ink); }
.prop .where-pill { background: var(--white); border-color: var(--fix-line); }
.lean-ok { display: inline-flex; align-items: center; gap: 6px; margin-left: auto; color: var(--sage-ink); white-space: nowrap; }
.lean-ok::before { content: "✓"; display: inline-grid; place-items: center; width: 16px; height: 16px; border-radius: 50%; background: var(--sage); color: var(--paper); font-size: 10.5px; font-weight: 600; }
.prop h4 { font-size: 21px; line-height: 1.28; letter-spacing: -.006em; }
.prop-body { font-size: 16.5px; line-height: 1.52; }
.prop-body b { font: 600 13px/1 var(--sans); color: var(--alt-ink); }
.diff, .opts { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px; }
.diff > div, .opt { padding: 14px 16px 16px; border-radius: 10px; background: var(--white); border: 1px solid var(--fix-line); }
.diff-k { margin-bottom: 8px; font: 600 11px/1.4 var(--sans); letter-spacing: .07em; text-transform: uppercase; color: var(--muted); }
.diff-t { font-size: 16px; line-height: 1.6; color: var(--body); overflow-wrap: break-word; }
.diff del, .diff ins { padding: 1px 3px; border-radius: 3px; -webkit-box-decoration-break: clone; box-decoration-break: clone; }
.diff del { background: #F6DFE1; color: var(--rose-ink); text-decoration: line-through; text-decoration-color: var(--rose-2); }
.diff ins { background: var(--fix-pill); color: var(--fix-ink); text-decoration: none; }
.opt { border-color: var(--alt-line); }
.opt-k { display: inline-block; padding: 5px 9px; border-radius: 7px; background: var(--ink); color: var(--paper); font: 600 12px/1 var(--sans); letter-spacing: .02em; }
.opt-h { margin-top: 12px; font-size: 18px; line-height: 1.3; color: var(--ink); }
.opt-d { margin-top: 8px; font-size: 15.5px; line-height: 1.5; }
.alt-vigente { padding: 13px 16px 14px; border-radius: 10px; background: var(--white); border: 1px solid var(--alt-line); border-left: 3px solid var(--rose-2); }
.opt-draft { margin-top: 12px; padding: 10px 12px 11px; border-radius: 8px; background: #F5F8FB; border-left: 3px dashed #2B5B84; }
.opt-draft-k { margin-bottom: 5px; font: 600 10.5px/1.3 var(--sans); letter-spacing: .07em; text-transform: uppercase; color: #2B5B84; }
.opt-draft-t { font-size: 14.5px; line-height: 1.55; color: var(--body); overflow-wrap: break-word; }
.prop-ref { padding-top: 12px; border-top: 1px solid var(--fix-line); font: 400 12.5px/1.45 var(--sans); color: var(--muted); overflow-wrap: anywhere; }
.alt .prop-ref { border-top-color: var(--alt-line); }
.prop-empty { margin-top: 28px; padding: 30px 24px; border: 1px dashed var(--line-2); border-radius: 14px; text-align: center; font: 400 14.5px/1.5 var(--sans); color: var(--muted); }

/* colophon */
.colophon {
  margin-top: 136px; padding: 26px 0 56px; border-top: 1px solid var(--line);
  display: grid; grid-template-columns: minmax(0, 1.6fr) minmax(0, 1fr); gap: 16px 56px;
  font: 400 13px/1.6 var(--sans); color: var(--muted);
}
.colophon p + p { margin-top: 4px; }
.colophon .right { text-align: right; }
.colophon code { font: inherit; }

/* page index: one nav. Below 1180px it is a sticky bar (current section, numbered strip, sheet);
   from 1180px it is a fixed rail left of the reading column, and the dossier band runs under it */
.toc {
  position: sticky; top: 0; z-index: 50; background: var(--paper); border-bottom: 1px solid var(--line);
  font-family: var(--sans); transition: background-color .2s, border-color .2s;
}
.toc.in-dossier { background: var(--dossier); border-bottom-color: var(--dossier-line); }
.toc-bar { display: flex; align-items: center; gap: 12px; height: 52px; max-width: var(--page); margin: 0 auto; padding: 0 var(--gutter); }
.toc-toggle {
  all: unset; box-sizing: border-box; display: inline-flex; align-items: center; gap: 9px; flex: 0 0 auto; min-width: 0; max-width: 66%;
  height: 36px; padding: 0 11px 0 13px; border-radius: 10px; background: var(--white); border: 1px solid var(--line-2);
  font: 500 13.5px/1 var(--sans); color: var(--ink); cursor: pointer; transition: border-color .16s;
}
.toc-toggle:hover, .toc-toggle[aria-expanded="true"] { border-color: var(--ink); }
.toc-toggle:focus-visible { outline: 2px solid var(--blue); outline-offset: 2px; }
.toc-word { flex: none; font: 600 11px/1 var(--sans); letter-spacing: .07em; text-transform: uppercase; color: var(--faint); }
.toc-now { min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-weight: 600; line-height: 1.3; }
.toc-toggle svg { flex: none; color: var(--muted); transition: transform .18s; }
.toc-toggle[aria-expanded="true"] svg { transform: rotate(180deg); }
.toc-strip {
  position: relative; display: flex; align-items: center; gap: 3px; flex: 1 1 0; min-width: 0;
  padding: 3px 0; overflow-x: auto; overscroll-behavior-x: contain; scrollbar-width: none;
}
.toc-strip::-webkit-scrollbar { display: none; }
.toc-strip a {
  flex: none; display: grid; place-items: center; width: 32px; height: 32px; border-radius: 9px;
  font: 600 12.5px/1 var(--sans); color: var(--muted); text-decoration: none; transition: background-color .16s, color .16s;
}
.toc-strip a:first-child { margin-left: auto; }
.toc-strip a:hover { color: var(--ink); }
.toc-strip a.sp { background: var(--dossier); box-shadow: inset 0 0 0 1px var(--dossier-line); color: var(--ink); }
.toc.in-dossier .toc-strip a.sp { background: var(--paper); }
.toc-strip a.on, .toc.in-dossier .toc-strip a.on { background: var(--ink); box-shadow: none; color: var(--paper); }
.toc-strip i { flex: none; width: 1px; height: 16px; margin: 0 6px; background: var(--line-2); }
.toc-panel {
  display: none; position: absolute; left: 0; right: 0; top: 100%; max-height: 78vh; overflow-y: auto; overscroll-behavior: contain;
  padding: 20px var(--gutter) 24px; background: var(--paper); border-top: 1px solid var(--line); border-bottom: 1px solid var(--line-2);
  box-shadow: 0 26px 40px -30px rgba(20, 20, 19, .4);
}
.toc.open .toc-panel { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px 32px; align-items: start; }
.toc-shade { position: fixed; inset: 0; z-index: 45; background: rgba(20, 20, 19, .2); }
.toc-label {
  display: flex; align-items: baseline; gap: 8px; margin-bottom: 8px; padding-left: 12px;
  font: 600 11px/1.4 var(--sans); letter-spacing: .07em; text-transform: uppercase; color: var(--faint); text-decoration: none;
}
.toc ul { list-style: none; margin: 0; padding: 0; border-left: 1px solid var(--line); }
.toc li a {
  display: flex; align-items: baseline; margin-left: -1px; padding: 10px 8px 10px 11px; border-left: 2px solid transparent;
  font: 500 14.5px/1.3 var(--sans); color: var(--muted); text-decoration: none; transition: color .16s, border-color .16s;
}
.toc li a b { flex: none; font-weight: 600; color: var(--faint); transition: color .16s; }
.toc li a i { flex: none; font-style: normal; white-space: pre; color: var(--stone); }
.toc li a:hover { color: var(--ink); }
.toc li a[aria-current] { border-left-color: var(--ink); color: var(--ink); font-weight: 600; }
.toc li a[aria-current] b { color: var(--ink); }
.toc-special { padding: 13px 8px 8px; border-radius: 12px; background: var(--dossier); border: 1px solid var(--dossier-line); transition: background-color .2s, border-color .2s; }
.toc-special .toc-label { padding-left: 5px; color: var(--ink); }
.toc-special .toc-label::before { content: ""; flex: none; width: 7px; height: 7px; border-radius: 2px; background: var(--ochre); transform: translateY(-1px) rotate(45deg); }
.toc-special .toc-label[aria-current] { text-decoration: underline; text-decoration-color: var(--ochre); text-decoration-thickness: 2px; text-underline-offset: 4px; }
.toc-special ul { border-left-color: var(--dossier-line); }
.toc-special li a { color: var(--body); }
.toc-special li a b { color: var(--muted); }
.toc-special li a[aria-current] { border-left-color: var(--ochre); color: var(--ink); }
.toc.in-dossier .toc-special { background: var(--paper); border-color: var(--dossier-rule); }
/* salario mínimo: four shocks as before-and-after bars, then every mention as one split bar */
.shock .rose { --pc: var(--rose-2); } .shock .ochre { --pc: var(--ochre-2); }
.shock .blue { --pc: var(--blue-2); } .shock .sage { --pc: var(--sage-2); }
.shock .proof-fig { flex: none; }
.shock + .fig-note { margin: 18px auto 0; max-width: 700px; }
.sm-key { display: flex; flex-wrap: wrap; gap: 4px 16px; margin-bottom: 14px; }
.sm-key span { display: inline-flex; align-items: center; gap: 7px; }
.sm-key i { width: 16px; height: 8px; border-radius: 4px; background: var(--pc); }
.sm-key i.to { opacity: .4; }
.sm-row { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 2px 14px; align-items: baseline; }
.sm-row + .sm-row { margin-top: 13px; }
.sm-row > b { font-size: 13.5px; white-space: nowrap; font-variant-numeric: tabular-nums lining-nums; }
.sm-bar { grid-column: 1 / -1; position: relative; height: 12px; margin-top: 5px; border-radius: 6px; overflow: hidden; background: var(--surface); box-shadow: inset 0 0 0 1px var(--line); }
.sm-bar i { position: absolute; left: 0; top: 0; bottom: 0; background: var(--pc); }
.sm-bar i.to { opacity: .4; }
.sm-bar i.open { opacity: 1; background: repeating-linear-gradient(135deg, var(--pc) 0 2px, transparent 2px 6px); }
.share { display: flex; gap: 2px; height: 46px; margin-top: 18px; border-radius: 8px; overflow: hidden; }
.share span { display: grid; place-items: center; min-width: 0; font: 600 12.5px/1 var(--sans); color: var(--ink); font-variant-numeric: tabular-nums lining-nums; }
.share .sage { background: var(--sage-2); } .share .ochre { background: var(--ochre-2); } .share .stone { background: var(--stone); }
.share .blue { background: var(--blue-2); } .share .plain, .dab.plain { background: var(--line); box-shadow: inset 0 0 0 1px var(--line-2); }
.share + .legend { margin-top: 14px; }
.canvas + .ledger { margin-top: 8px; }
.ledger tbody th .dab { margin-right: 10px; }
.lawlist { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 0 32px; margin: 12px 0 0; padding: 0; list-style: none; font: 400 14px/1.35 var(--sans); color: var(--ink); }
.lawlist li { display: flex; justify-content: space-between; align-items: baseline; gap: 14px; padding: 11px 0; border-bottom: 1px solid var(--line); }
.lawlist em { flex: none; font-style: normal; color: var(--muted); white-space: nowrap; }
.lawlist + .fig-note { margin-top: 16px; }
@media (min-width: 1180px) {
  :root { --rail: 220px; --bar: 0px; --vw: calc(100vw - 220px); --hero-text: 468px; }
  body { padding-left: var(--rail); }
  .toc, .toc.in-dossier {
    position: fixed; left: 0; top: 0; bottom: 0; z-index: 40; width: var(--rail); padding: 26px 8px 24px 16px;
    background: none; border: 0; overflow-y: auto; overscroll-behavior: contain; scrollbar-width: none;
  }
  .toc::-webkit-scrollbar { display: none; }
  .toc-bar, .toc-shade { display: none; }
  .toc-panel, .toc.open .toc-panel {
    display: block; position: static; max-height: none; overflow: visible; padding: 0; background: none; border: 0; box-shadow: none;
  }
  .toc-group + .toc-group { margin-top: 22px; }
  .toc li a { padding: 6px 0 6px 10px; font-size: 13px; letter-spacing: -.005em; }
  .toc-special, .toc-prop { padding-inline: 6px; }
  /* the dossier band stays full-bleed: it slides back under the rail */
  .frontera { margin-left: calc(var(--rail) * -1); padding-left: var(--rail); }
}

@media (max-width: 900px) {
  :root { --gutter: 20px; }
  .nav { padding-block: 16px; }
  .hero { grid-template-columns: minmax(0, 1fr); min-height: 0; }
  .hero-plot { position: relative; inset: auto; height: 62vw; min-height: 240px; max-height: 420px; }
  .hero-art figcaption { position: static; max-width: none; padding: 6px var(--gutter) 0; }
  .hero-text { padding: 20px var(--gutter) 36px; max-width: 640px; }
  .strip { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .strip > div:nth-child(-n+2) { border-bottom: 1px solid var(--line); }
  .strip.five { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .strip.five > div:nth-child(-n+4) { border-bottom: 1px solid var(--line); }
  .also-sub { margin-top: 64px; }
  .alcance { padding-top: 88px; }
  .epi { padding: 0 22px 2px; }
  .epi-head { display: none; }
  .epi-row { grid-template-columns: minmax(0, 1fr); gap: 12px; }
  .epi-l { display: block; }
  .ledger { padding: 4px 18px 6px; }
  .finding { padding-top: 88px; }
  .cards { grid-template-columns: 1fr; }
  .minis { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .also { margin-top: 80px; }
  .canvas, .also .canvas { padding: 28px 0 28px; }
  .metrics, .takeaways { grid-template-columns: 1fr; }
  .readout { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .readout > div, .readout > div:first-child { padding: 20px 0 22px; border-left: 0; }
  .readout > div:nth-child(even) { padding-left: 20px; border-left: 1px solid var(--line); }
  .readout > div:nth-child(n+3) { border-top: 1px solid var(--line); }
  .metric, .metric:first-child, .metric:last-child { padding: 24px 0 26px; border-left: 0; }
  .metric + .metric { border-top: 1px solid var(--line); }
  .takeaways > div, .takeaways > div + div { padding: 24px 0 26px; border-left: 0; }
  .takeaways > div + div { border-top: 1px solid var(--line); }
  .cff { grid-template-columns: minmax(0, 1fr); gap: 32px; }
  .inspect { min-height: 0; }
  .colophon { grid-template-columns: 1fr; margin-top: 96px; }
  .colophon .right { text-align: left; }
  .frontera { margin-top: 96px; padding: 56px 0 76px; }
  .dossier-head { grid-template-columns: minmax(0, 1fr); }
  .bloque { margin-top: 64px; padding-top: 56px; }
  .frontera .canvas { padding: 26px 16px 24px; }
  .strip.trio { grid-template-columns: 1fr; }
  .strip.trio > div:nth-child(-n+2) { border-bottom: 0; }
  .strip.trio > div + div { border-top: 1px solid var(--line); }
  .readout.tri { grid-template-columns: 1fr; }
  .readout.tri > div:nth-child(even) { padding-left: 0; border-left: 0; }
  .readout.tri > div + div { border-top: 1px solid var(--line); }
  .readout.tri .u { max-width: none; }
  .proofs { grid-template-columns: minmax(0, 1fr); }
  .bands { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .lawlist { grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 0 24px; }
  .head.sub { margin-top: 56px; }
  .prop-key { grid-template-columns: minmax(0, 1fr); }
  .prop-dir { margin-top: 64px; }
  .filter-row { grid-template-columns: minmax(0, 1fr); }
}
@media (max-width: 760px) {
  .diff, .opts { grid-template-columns: minmax(0, 1fr); }
}
@media (max-width: 560px) {
  body { font-size: 17px; }
  .kicker, h2 { font-size: 23px; }
  .card { padding: 22px 20px 20px; }
  .card h3 { font-size: 20px; }
  .minis { grid-template-columns: 1fr; }
  .mini { padding: 18px 20px; }
  .mini h3 { font-size: 17.5px; }
  .seg { display: flex; }
  .seg-row .seg { flex: 1 1 auto; }
  .card dl div { grid-template-columns: 1fr; gap: 1px; }
  .count { margin-left: 0; }
  .strip.five .n { font-size: 29px; }
  .ledger .opt { display: none; }
  .ledger tbody th { font-size: 16px; }
  .metric .v { font-size: 38px; }
  .metric .v.wrap { font-size: 30px; }
  .readout .v { font-size: 25px; }
  .strip { gap: 0 20px; }
  .strip .n { font-size: 29px; }
  .inspect .v { font-size: 30px; }
  .inspect .v small { display: block; margin: 8px 0 0; }
  .pill { height: 38px; }
  .nav-go { display: none; }
  .frontera h2 { font-size: 31px; }
  .bloque h3 { font-size: 23px; }
  .dossier-intro { font-size: 18px; }
  .s-b .pill { height: 34px; }
  .toc.open .toc-panel { grid-template-columns: minmax(0, 1fr); }
  .toc-bar { gap: 10px; }
  .seg.wrap button { height: auto; min-height: 30px; padding-block: 6px; line-height: 1.3; white-space: normal; }
  .readout.fine .v { font-size: 21px; }
  .proof { padding: 20px 18px 20px; }
  .proof h4, .head.sub h4 { font-size: 20px; }
  .proof-fig { padding: 16px 14px 14px; }
  .count.proved { margin-left: 0; }
  .prop { padding: 20px 18px 18px 22px; }
  .prop h4 { font-size: 19.5px; }
  .prop-group-head h3, .prop-dir h3 { font-size: 22px; }
  .lean-ok { margin-left: 0; }
  .readout.ba .v { font-size: 22px; }
  .lawlist { grid-template-columns: minmax(0, 1fr); }
  .share { height: 40px; }
  .share span { font-size: 11.5px; }
}
@media (prefers-reduced-motion: reduce) {
  html { scroll-behavior: auto; }
  *, *::before, *::after { transition: none !important; animation: none !important; }
}
"""

JS = r"""
const D = __DATA__;
const NS = 'http://www.w3.org/2000/svg';
const INK = '#141413', PAPER = '#FAF9F5', MUTED = '#6B6A64';
const TINT = {
  rose: ['#C96A76', '#D9778A', '#E6A6B1'],
  sage: ['#788C5D', '#8AA16D', '#B1C19B'],
  blue: ['#5B8AB8', '#6A9BCC', '#A9C6E2'],
  ochre: ['#C89446', '#D4A359', '#E6CA9B'],
  stone: ['#B8B5A9', '#C8C5BA', '#D9D6CC'],
};
const TEXT = { rose: '#A24857', sage: '#55683D', blue: '#3D6A96', ochre: '#8A6223' };
const PROP = '#2B5B84';
const $ = (s, root) => (root || document).querySelector(s);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const n1 = v => Math.round(v * 10) / 10;

// mulberry32: every drawing below is a pure function of its seed and the container size
function prng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
function el(tag, attrs, parent) {
  const n = document.createElementNS(NS, tag);
  for (const k in attrs) n.setAttribute(k, attrs[k]);
  if (parent) parent.appendChild(n);
  return n;
}
function label(parent, x, y, str, attrs) {
  const t = el('text', Object.assign({ x: n1(x), y: n1(y), 'font-size': 12.5, fill: MUTED, 'text-anchor': 'middle' }, attrs || {}), parent);
  t.textContent = str;
  return t;
}

// Hand-ruled graph paper: 24px cells, ragged line ends, a few skipped and doubled rules.
function drawPaper(parent, W, H, seed, cell) {
  const r = prng(seed), d = ['', ''];
  const rule = (vertical, pos, i) => {
    const span = vertical ? H : W;
    if (r() < 0.1) return;
    const a = span * 0.24 * r() * r(), b = span - span * 0.24 * r() * r();
    const p = Math.round(pos) + 0.5, k = i % 4 === 0 ? 1 : 0;
    d[k] += vertical ? `M${p} ${n1(a)}V${n1(b)}` : `M${n1(a)} ${p}H${n1(b)}`;
    if (r() < 0.09) {
      const a2 = a + span * 0.1 * r(), b2 = b - span * 0.2 * r();
      d[0] += vertical ? `M${p + 2} ${n1(a2)}V${n1(b2)}` : `M${n1(a2)} ${p + 2}H${n1(b2)}`;
    }
  };
  let i = 0;
  for (let x = cell * 0.5; x < W; x += cell) rule(true, x, i++);
  i = 2;
  for (let y = cell * 0.5; y < H; y += cell) rule(false, y, i++);
  el('path', { d: d[0], fill: 'none', stroke: INK, 'stroke-opacity': 0.075 }, parent);
  el('path', { d: d[1], fill: 'none', stroke: INK, 'stroke-opacity': 0.13 }, parent);
}

// Dabs are short pastel strokes, batched into one path per tint, width and opacity.
function Dabs() { this.buckets = new Map(); }
Dabs.prototype.add = function (color, width, opacity, x1, y1, x2, y2) {
  const key = color + '|' + width + '|' + opacity;
  this.buckets.set(key, (this.buckets.get(key) || '') + `M${n1(x1)} ${n1(y1)}L${n1(x2)} ${n1(y2)}`);
};
Dabs.prototype.render = function (parent) {
  const g = el('g', { fill: 'none', 'stroke-linecap': 'round', filter: 'url(#crayon)' }, parent);
  for (const [key, d] of this.buckets) {
    const [color, width, opacity] = key.split('|');
    el('path', { d, stroke: color, 'stroke-width': width, 'stroke-opacity': opacity }, g);
  }
  return g;
};
const WIDTHS = [0.78, 1, 1.24], ALPHAS = [0.58, 0.76, 0.93];

// One stream: `n` parallel strands of dabs following y = f(x).
// alive(x) thins a stream where another takes over; sparse(x) opens the gaps between dabs.
function stream(dabs, r, o) {
  for (let s = 0; s < o.n; s++) {
    const off = (o.n === 1 ? 0 : (s / (o.n - 1) - 0.5) * o.thick) + (o.shift || 0);
    let x = o.x0 - r() * o.len;
    while (x < o.x1) {
      const len = o.len * (0.62 + 0.76 * r());
      const sp = o.sparse ? o.sparse(x) : 0;
      const keep = o.alive ? o.alive(x) : 1;
      const a = r(), b = r(), c = r(), e = r(), f = r(), g = r();
      if (a < keep && b >= sp * 0.5) {
        const j = o.jit * (1 + sp * 2.2);
        const tint = o.tint[c < 0.46 ? 0 : (c < 0.82 ? 1 : 2)];
        dabs.add(tint, n1(o.w * WIDTHS[Math.floor(e * 3)]), ALPHAS[Math.floor(f * 3)],
          x, o.f(x) + off + (g - 0.5) * j, x + len, o.f(x + len) + off + (r() - 0.5) * j);
      }
      x += len + o.gap * (0.35 + 1.3 * r()) * (1 + sp * 3.4);
    }
  }
}

// A year-by-year series as a path: flat inside each year, eased across each 1 January.
function stepped(vals, xs, soft) {
  const step = xs[1] - xs[0];
  return x => {
    let v = vals[0];
    for (let k = 0; k < vals.length - 1; k++) {
      const t = clamp((x - (xs[k] + xs[k + 1]) / 2) / (step * soft) + 0.5, 0, 1);
      v += (vals[k + 1] - vals[k]) * t * t * (3 - 2 * t);
    }
    return v;
  };
}

// The two readings of LFT art. 68: one sage stream while they agree (2026 and 2030),
// a blue and a rose stream while they differ (2027-2029).
function readings(dabs, r, g) {
  const fB = x => g.y(stepped(D.literal, g.xs, g.soft)(x));
  const fR = x => g.y(stepped(D.cuarto, g.xs, g.soft)(x));
  const step = g.xs[1] - g.xs[0];
  const xSplit = (g.xs[0] + g.xs[1]) / 2 - step * g.soft / 2;
  const xJoin = (g.xs[3] + g.xs[4]) / 2 + step * g.soft / 2;
  const mIn = step * g.blend, mOut = step * 0.09;
  const apart = x => clamp((x - xSplit + mIn) / (2 * mIn), 0, 1) * clamp((xJoin + mOut - x) / (2 * mOut), 0, 1);
  const base = { n: g.n, thick: g.thick, w: g.w, len: g.len, gap: g.gap, jit: g.jit };
  if (g.between) {
    for (let k = 1; k <= g.between; k++) {
      const t = k / (g.between + 1);
      const tint = t < 0.36 ? [TINT.blue[2], TINT.blue[2], TINT.blue[1]]
        : t > 0.64 ? [TINT.rose[2], TINT.rose[2], TINT.rose[1]] : [TINT.ochre[2], TINT.ochre[1], TINT.ochre[2]];
      const edge = Math.abs(t - 0.5) * 2;
      stream(dabs, r, Object.assign({}, base, {
        n: 1, f: x => fB(x) * (1 - t) + fR(x) * t, x0: xSplit, x1: xJoin, tint,
        w: g.w * 0.9, jit: g.jit * 2.6,
        alive: x => clamp((fR(x) - fB(x) - g.thick * 1.1) / (g.thick * 1.4), 0, 1) * apart(x),
        sparse: () => g.betweenSparse * (1 - 0.45 * edge * edge),
      }));
    }
  }
  const lean = g.thick * g.lean;
  stream(dabs, r, Object.assign({}, base, { f: fR, x0: xSplit - mIn, x1: xJoin + mOut, tint: TINT.rose, alive: apart, shift: lean }));
  stream(dabs, r, Object.assign({}, base, { f: fB, x0: xSplit - mIn, x1: xJoin + mOut, tint: TINT.blue, alive: apart, shift: -lean }));
  stream(dabs, r, Object.assign({}, base, {
    f: fB, x0: g.x0, x1: g.x1, tint: TINT.sage, thick: g.thick * (1 + 2 * g.lean),
    alive: x => 1 - apart(x), sparse: g.tail,
  }));
  return { fB, fR, xJoin };
}

function drawHero() {
  const box = $('#hero-plot'), svg = $('svg', box);
  const W = box.clientWidth, H = box.clientHeight;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.replaceChildren();
  drawPaper(svg, W * 0.97, H, 11, 24);
  const k = clamp(W / 780, 0.5, 1.5);
  const xs = D.years.map((_, i) => W * (0.14 + 0.172 * i));
  const y = v => H * 0.74 - (v - D.cuarto[0]) / (D.literal[4] - D.cuarto[0]) * H * 0.44;
  const thick = 46 * k, dabs = new Dabs();
  const tailFrom = xs[4] + 0.05 * W, tailTo = W;
  const { fB, fR } = readings(dabs, prng(2027), {
    xs, y, soft: 0.96, blend: 0.2, lean: 0.2, n: 12, thick, w: 3.6 * k, len: 13 * k, gap: 4 * k, jit: 2.6 * k,
    x0: -12, x1: tailTo, between: 11, betweenSparse: 0.6,
    tail: x => Math.pow(clamp((x - tailFrom) / (tailTo - tailFrom), 0, 1), 1.3) * 0.95,
  });
  dabs.render(svg);
  const small = W < 520, yAxis = H - (small ? 12 : 22);
  D.years.forEach((yr, i) => {
    el('path', { d: `M${n1(xs[i])} ${yAxis - 20}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    label(svg, xs[i], yAxis, yr, { 'font-size': small ? 11 : 12.5 });
  });
  const fs = small ? 11 : 12.5;
  label(svg, xs[2], fB(xs[2]) - thick * 0.7 - 13 * k, small ? 'Art. 66 literal' : 'Lectura literal del art. 66', { fill: TEXT.blue, 'font-size': fs, 'font-weight': 500 });
  label(svg, xs[2] + (xs[1] - xs[0]) * 0.36, fR(xs[2]) + thick * 0.7 + 26 * k, small ? 'Transitorio Cuarto' : 'Lectura del transitorio Cuarto', { fill: TEXT.rose, 'font-size': fs, 'font-weight': 500 });
  label(svg, xs[4] - (xs[1] - xs[0]) * 0.05, fB(xs[4]) - thick * 0.7 - 13 * k, small ? 'Coinciden' : 'En 2030 coinciden', { fill: TEXT.sage, 'font-size': fs, 'font-weight': 500 });
}

// ---- Hallazgo 1: filters --------------------------------------------------------------------
const cards = [...document.querySelectorAll('#cards .card')];
document.querySelectorAll('#filters .pill').forEach(btn => btn.addEventListener('click', () => {
  document.querySelectorAll('#filters .pill').forEach(b => b.setAttribute('aria-pressed', b === btn));
  const f = btn.dataset.filter;
  cards.forEach(c => {
    c.hidden = !(f === 'all' || (f === 'featured' ? c.dataset.featured === 'true' : c.dataset.level === f || c.dataset.kind === f));
  });
}));

// ---- Apartado especial E: Constitución, filters ----------------------------------------------
const cpeumCards = [...document.querySelectorAll('#cpeum-cards .card')];
document.querySelectorAll('#cpeum-filters .pill').forEach(btn => btn.addEventListener('click', () => {
  document.querySelectorAll('#cpeum-filters .pill').forEach(b => b.setAttribute('aria-pressed', b === btn));
  const f = btn.dataset.filter;
  cpeumCards.forEach(c => { c.hidden = !(f === 'all' || c.dataset.group === f); });
}));

// ---- Apartado especial F: Ley de Amparo, filters ---------------------------------------------
const amparoCards = [...document.querySelectorAll('#amparo-cards .card')];
document.querySelectorAll('#amparo-filters .pill').forEach(btn => btn.addEventListener('click', () => {
  document.querySelectorAll('#amparo-filters .pill').forEach(b => b.setAttribute('aria-pressed', b === btn));
  const f = btn.dataset.filter;
  amparoCards.forEach(c => { c.hidden = !(f === 'all' || c.dataset.group === f); });
}));

// ---- Apartado especial G: CNPP, filters ------------------------------------------------------
const cnppCards = [...document.querySelectorAll('#cnpp-cards .card')];
document.querySelectorAll('#cnpp-filters .pill').forEach(btn => btn.addEventListener('click', () => {
  document.querySelectorAll('#cnpp-filters .pill').forEach(b => b.setAttribute('aria-pressed', b === btn));
  const f = btn.dataset.filter;
  cnppCards.forEach(c => { c.hidden = !(f === 'all' || c.dataset.group === f); });
}));

// ---- Hallazgo 2: jornada --------------------------------------------------------------------
let year = 2027;
let chart = null;

function drawChart() {
  const box = $('#chart'), svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 330 : 430;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 30 : 58, mR = small ? 2 : 18, mT = 34, mB = small ? 52 : 62;
  const colW = (W - mL - mR) / 5;
  const xs = D.years.map((_, i) => mL + colW * (i + 0.5));
  const lo = D.cuarto[0] - 0.8, hi = D.literal[4] + 0.75;
  const y = v => mT + (hi - v) / (hi - lo) * (H - mT - mB);
  const thick = small ? 15 : 23;
  for (let v = D.cuarto[0]; v <= D.literal[4]; v++) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    label(svg, mL - 10, y(v) + 4, v + ' h', { 'text-anchor': 'end', 'font-size': small ? 11.5 : 12.5 });
  }
  const dabs = new Dabs();
  const geo = readings(dabs, prng(68), {
    xs, y, soft: 0.5, n: small ? 6 : 8, thick, w: small ? 2.5 : 3.1, len: small ? 8 : 11, gap: small ? 3 : 3.8, jit: small ? 1.6 : 2.2,
    x0: mL + 6, x1: W - mR + 2, blend: 0.07, lean: 0, between: 0,
  });
  dabs.render(svg);
  const veils = D.years.map((_, i) => el('rect', {
    class: 'veil', x: n1(mL + colW * i), y: 0, width: n1(colW), height: H - mB + 12, fill: PAPER,
  }, svg));
  const axis = el('g', {}, svg), notes = el('g', {}, svg);
  D.years.forEach((yr, i) => {
    if (i === 0) return;
    const hit = el('rect', { class: 'col-hit', x: n1(mL + colW * i), y: 0, width: n1(colW), height: H, fill: 'transparent' }, svg);
    hit.addEventListener('click', () => setYear(yr));
  });
  chart = { xs, y, thick, H, mB, mL, mR, W, colW, small, veils, axis, notes };
  paintYear();
}

function paintYear() {
  if (!chart) return;
  const c = chart, sel = D.years.indexOf(year);
  c.veils.forEach((v, i) => v.setAttribute('opacity', i === sel ? 0 : 0.44));
  c.axis.replaceChildren();
  D.years.forEach((yr, i) => {
    const on = i === sel;
    label(c.axis, c.xs[i], c.H - c.mB + 32, yr, { fill: on ? INK : MUTED, 'font-weight': on ? 600 : 400, 'font-size': c.small ? 12 : 13.5 });
    label(c.axis, c.xs[i], c.H - c.mB + 50, (c.small ? '' : 'semana de ') + D.ordinary[i] + ' h', { fill: on ? INK : '#87867F', 'font-size': c.small ? 11 : 12.5 });
  });
  c.notes.replaceChildren();
  const g = el('g', { class: 'note' }, c.notes);
  const x = c.xs[sel], vB = D.literal[sel], vR = D.cuarto[sel];
  const tx = (str) => clamp(x, c.mL + str.length * 3.4, c.W - c.mR - str.length * 3.4);
  const fs = c.small ? 12 : 13.5;
  if (vB !== vR) {
    const top = c.y(vB) + c.thick / 2 + 9, bot = c.y(vR) - c.thick / 2 - 9;
    el('path', { d: `M${n1(x - 5)} ${n1(top)}h10M${n1(x)} ${n1(top)}V${n1(bot)}M${n1(x - 5)} ${n1(bot)}h10`, fill: 'none', stroke: INK, 'stroke-width': 1.1 }, g);
    const gap = vB - vR, mid = (top + bot) / 2 + 4;
    const right = x + 12 + 80 < c.W - c.mR;
    label(g, right ? x + 12 : x - 12, mid, `brecha de ${gap} h`, { fill: INK, 'font-weight': 600, 'font-size': fs, 'text-anchor': right ? 'start' : 'end' });
    const a = c.small ? `Art. 66: ${vB} h` : `Art. 66 literal: ${vB} h al doble`;
    const b = c.small ? `Cuarto: ${vR} h` : `Transitorio Cuarto: ${vR} h al doble`;
    label(g, tx(a), c.y(vB) - c.thick / 2 - 12, a, { fill: TEXT.blue, 'font-weight': 600, 'font-size': fs });
    label(g, tx(b), c.y(vR) + c.thick / 2 + 23, b, { fill: TEXT.rose, 'font-weight': 600, 'font-size': fs });
  } else {
    const a = c.small ? `Ambas: ${vB} h` : `Ambas lecturas: ${vB} h al doble`;
    label(g, tx(a), c.y(vB) - c.thick / 2 - 12, a, { fill: TEXT.sage, 'font-weight': 600, 'font-size': fs });
    label(g, tx('sin brecha'), c.y(vB) + c.thick / 2 + 23, 'sin brecha', { fill: INK, 'font-weight': 600, 'font-size': fs });
  }
}

function paintMetrics() {
  const j = D.jornada[year];
  $('#callout').innerHTML = `<strong>${j.lead}</strong> ${j.callout}`;
  const gap = j.pay_a - j.pay_b;
  $('#m-pay-dab').className = 'dab ' + (gap ? 'rose' : 'sage');
  $('#m-pay-v').innerHTML = gap ? `${j.pay_a}<small>frente a</small>${j.pay_b}` : '0';
  $('#m-pay-u').textContent = gap
    ? `horas de salario por una semana con ${j.ot} horas extra, en ${year}`
    : `horas de salario de diferencia, en ${year}`;
  $('#m-pay-d').textContent = j.pay;
  $('#m-spread-v').textContent = `+${j.spread}%`;
  $('#m-spread-u').textContent = `entre el valor más bajo y el más alto de una hora de trabajo, en ${year}`;
  document.querySelectorAll('#m-spread-steps button').forEach(b => b.setAttribute('aria-current', +b.dataset.year === year));
}

function setYear(yr) {
  year = yr;
  document.querySelectorAll('#year-pills .pill').forEach(b => b.setAttribute('aria-pressed', +b.dataset.year === yr));
  paintYear();
  paintMetrics();
}
document.querySelectorAll('[data-year]').forEach(b => b.addEventListener('click', () => setYear(+b.dataset.year)));
{
  const steps = $('#m-spread-steps'), max = Math.max(...Object.values(D.jornada).map(j => +j.spread));
  steps.querySelectorAll('button').forEach(b => { $('i', b).style.height = Math.round(+D.jornada[b.dataset.year].spread / max * 44) + 'px'; });
}

// ---- Hallazgo 3: ISR 2026, the subsidio al empleo and worker IMSS quotas ----------------------
let isrMode = 'isr';
const isrPick = { isr: D.isr.initial, nomina: D.nomina.initial };
let isr = null;
const peso = c => '$' + Math.round(c / 100).toLocaleString('en-US');
const compact = c => c >= 1e8 ? '$' + (c / 1e8).toFixed(3) + 'M' : '$' + (c / 1e5).toFixed(1) + 'k';

// Dabs along one straight or flat run, cut cleanly at both ends.
function run(svg, id, seed, x0, x1, f, tint, o) {
  const clip = el('clipPath', { id }, svg);
  el('rect', { x: n1(x0), y: -40, width: n1(Math.max(0, x1 - x0)), height: 4000 }, clip);
  const dabs = new Dabs();
  stream(dabs, prng(seed), Object.assign({ x0, x1, f, tint }, o));
  el('g', { 'clip-path': `url(#${id})` }, svg).appendChild(dabs.render(svg));
}

// Axes of a net-income chart: gross on x, net on y, both in centavos.
function frame(box, C, o) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 340 : 440;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = o.mL[small ? 0 : 1], mR = small ? 6 : 22, mT = 26, mB = small ? 40 : 46;
  const x = c => mL + (c - C.x0) / (C.x1 - C.x0) * (W - mL - mR);
  const y = c => mT + (C.y1 - c) / (C.y1 - C.y0) * (H - mT - mB);
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5, yAxis = H - mB;
  const fmt = small && o.compact ? compact : peso;
  for (let v = C.y0; v <= C.y1; v += C.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v > C.y0) label(svg, mL - 10, y(v) + 4, fmt(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  // C.xt0: first tick, when the window does not start on a multiple of the step
  const t0 = C.xt0 === undefined ? C.x0 : C.xt0, last = Math.round((C.x1 - t0) / C.xstep);
  for (let i = 0; i <= last; i++) {
    const v = t0 + i * C.xstep;
    el('path', { d: `M${n1(x(v))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && (last - i) % 2) continue;
    label(svg, x(v), yAxis + 27, fmt(v), { 'font-size': fs, 'text-anchor': i === last ? 'end' : (i === 0 && t0 === C.x0 ? 'start' : 'middle') });
  }
  return { svg, W, H, small, mL, mR, mT, x, y, fs, fb, yAxis };
}
const between = (f, a, b) => { const xa = f.x(a.g), xb = f.x(b.g), ya = f.y(a.net), yb = f.y(b.net); return px => ya + (yb - ya) * (px - xa) / (xb - xa); };
const strands = small => ({ n: small ? 4 : 5, thick: small ? 7 : 10, w: small ? 2.5 : 3.1, len: small ? 8 : 11, gap: small ? 3 : 3.8, jit: small ? 1.4 : 2 });
// Ochre wash over a dead zone, the dashed level of the last good income and the drop arrow.
function deadZone(f, wash, top, bottom, be) {
  const xT = f.x(top.g), xB = f.x(be.g), yTop = f.y(top.net), yBot = f.y(bottom.net);
  el('rect', { x: n1(xT), y: f.mT, width: n1(xB - xT), height: n1(f.yAxis - f.mT), fill: TINT.ochre[2], 'fill-opacity': 0.24 }, wash);
  el('path', { d: `M${n1(xT)} ${n1(yTop)}H${n1(xB)}L${n1(xT)} ${n1(yBot)}Z`, fill: TINT.ochre[1], 'fill-opacity': 0.4 }, wash);
  return { xT, xB, yTop, yBot };
}
function dropMarks(f, z) {
  el('path', { d: `M${n1(z.xT)} ${n1(z.yTop)}H${n1(z.xB)}`, stroke: INK, 'stroke-opacity': 0.5, 'stroke-dasharray': '4 4' }, f.svg);
  el('path', {
    d: `M${n1(z.xT)} ${n1(z.yTop + 7)}V${n1(z.yBot - 9)}M${n1(z.xT - 4.5)} ${n1(z.yBot - 15)}L${n1(z.xT)} ${n1(z.yBot - 8)}L${n1(z.xT + 4.5)} ${n1(z.yBot - 15)}`,
    fill: 'none', stroke: INK, 'stroke-width': 1.3, 'stroke-linejoin': 'round',
  }, f.svg);
  [[z.xT, z.yTop], [z.xT, z.yBot], [z.xB, z.yTop]].forEach(([cx, cy]) => el('circle', { cx: n1(cx), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, f.svg));
}

// One cliff: net income rises, drops on one centavo and only recovers at the break-even point.
function cliffChart(box, C, o) {
  const f = frame(box, C, o), { svg, small, mL, mR, mT, W, fs, fb } = f, L = C.labels;
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  const z = deadZone(f, wash, C.top, C.bottom, C.be), { xT, xB, yTop, yBot } = z;
  const s = strands(small);
  run(svg, o.id + '-a', o.seed, f.x(C.start.g), xT, between(f, C.start, C.top), TINT.sage, s);
  run(svg, o.id + '-b', o.seed + 10, xT, xB, between(f, C.bottom, C.be), TINT.rose, s);
  run(svg, o.id + '-c', o.seed + 20, xB, f.x(C.end.g), between(f, C.be, C.end), TINT.sage, s);
  dropMarks(f, z);
  // seven-figure amounts leave no room for the two-line label on a phone
  const tight = small && o.compact;
  if (!tight) label(svg, xT - 10, yTop - 28, L.cap, { 'text-anchor': 'end', 'font-size': fs });
  label(svg, xT - 10, yTop - 11, tight ? L.top_short : L.top, { 'text-anchor': 'end', fill: TEXT.sage, 'font-weight': 600, 'font-size': fb });
  if (small) label(svg, xT + 12, yBot + 19, L.bottom, { 'text-anchor': 'start', fill: TEXT.rose, 'font-weight': 600, 'font-size': fb });
  else label(svg, xT - 10, yBot + 5, L.bottom, { 'text-anchor': 'end', fill: TEXT.rose, 'font-weight': 600, 'font-size': fb });
  const yDrop = yTop + (yBot - yTop) * (small ? 0.22 : 0.3);
  label(svg, xT + 11, yDrop, L.drop, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': small ? 13 : 15.5 });
  if (!small) label(svg, xT + 11, yDrop + 17, L.sub, { 'text-anchor': 'start', fill: INK, 'font-size': fs });
  const mid = (xT + xB) / 2;
  if (small) {
    label(svg, mid, mT + 15, 'Zona muerta', { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
    label(svg, mid, mT + 30, L.dead_short, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, mid, mT + 17, L.dead, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fb });
  }
  if (!small) {
    label(svg, xB + 12, yTop + 21, L.be, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': fb });
    label(svg, xB + 12, yTop + 38, 'punto de equilibrio', { 'text-anchor': 'start', 'font-size': fs });
  } else {
    const be = small ? L.be : L.be + ', punto de equilibrio';
    const half = be.length * (small ? 3.3 : 3.6);
    label(svg, clamp(xB + (small ? 0 : half + 12), mL + half, W - mR - half), yTop - (small ? 13 : 12), be, { fill: INK, 'font-weight': 600, 'font-size': fb });
  }
  return Object.assign(f, { mark: el('g', {}, svg) });
}

// Two cliffs on one scale: the IMSS quota above the minimum wage and the end of the subsidio.
function nominaChart(box) {
  const N = D.nomina, f = frame(box, N, { mL: [52, 70] }), { svg, small, mL, mR, mT, W, fs, fb } = f;
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  const zones = N.cliffs.map(c => deadZone(f, wash, N[c.top], N[c.bottom], N[c.be]));
  const s = strands(small), xK = f.x(N.kink.g);
  const toKink = between(f, N.be1, N.kink), fromKink = between(f, N.kink, N.top2);
  run(svg, 'nom-a', 126, f.x(N.start.g), zones[0].xT, between(f, N.start, N.top1), TINT.sage, s);
  run(svg, 'nom-b', 136, zones[0].xT, zones[0].xB, between(f, N.bottom1, N.be1), TINT.rose, s);
  run(svg, 'nom-c', 146, zones[0].xB, zones[1].xT, px => (px < xK ? toKink(px) : fromKink(px)), TINT.sage, s);
  run(svg, 'nom-d', 156, zones[1].xT, zones[1].xB, between(f, N.bottom2, N.be2), TINT.rose, s);
  run(svg, 'nom-e', 166, zones[1].xB, f.x(N.end.g), between(f, N.be2, N.end), TINT.sage, s);
  zones.forEach((z, i) => {
    const c = N.cliffs[i];
    dropMarks(f, z);
    if (small) {
      const end = z.xT + 124 > W - mR, at = { 'text-anchor': end ? 'end' : 'start' }, tx = end ? W - mR : z.xT + 2;
      label(svg, tx, z.yBot + 19, c.drop, Object.assign({ fill: INK, 'font-weight': 600, 'font-size': 13 }, at));
      label(svg, tx, z.yBot + 34, 'zona muerta: ' + c.dead, Object.assign({ fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs }, at));
      return;
    }
    const cx = clamp((z.xT + z.xB) / 2, mL + 78, W - mR - 78);
    label(svg, cx, mT + 17, 'Zona muerta: ' + c.dead, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fb });
    label(svg, cx, mT + 34, c.range, { fill: TEXT.ochre, 'font-size': fs });
    label(svg, z.xT + 12, z.yBot + 27, c.drop, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': 15.5 });
    label(svg, z.xT + 12, z.yBot + 44, 'por ganar $0.01 más', { 'text-anchor': 'start', fill: INK, 'font-size': fs });
  });
  return Object.assign(f, { mark: el('g', {}, svg) });
}

function drawIsr() {
  const box = $('#isr-chart');
  isr = isrMode === 'isr' ? cliffChart(box, D.isr, { id: 'isr', seed: 96, mL: [52, 70] }) : nominaChart(box);
  paintIsr();
}

function paintIsr() {
  const nomina = isrMode === 'nomina', S = nomina ? D.nomina : D.isr, V = D.isr.views[isrMode], P = S.presets[isrPick[isrMode]];
  document.querySelectorAll('#isr-mode button').forEach(b => b.setAttribute('aria-pressed', b.dataset.mode === isrMode));
  document.querySelectorAll('[data-isr]').forEach(n => { n.hidden = n.dataset.isr !== isrMode; });
  document.querySelectorAll('.preset-row[data-isr] .pill').forEach(b => b.setAttribute('aria-pressed', b.dataset.preset === isrPick[b.parentNode.dataset.isr]));
  $('#isr-title').textContent = V.title;
  $('#isr-note').textContent = V.note;
  $('#isr-chart svg').setAttribute('aria-label', V.aria);
  $('#isr-callout').innerHTML = `<strong>${P.lead}</strong> ${P.callout}`;
  if (nomina) {
    $('#nom-g').textContent = P.g;
    $('#nom-i').textContent = P.isr;
    $('#nom-m').textContent = P.imss;
    $('#nom-n').textContent = P.net;
  } else {
    $('#isr-g').textContent = P.g;
    $('#isr-t').textContent = P.tariff;
    $('#isr-s').textContent = P.subsidy;
    $('#isr-n').textContent = P.net;
    $('#isr-w').textContent = `ISR retenido: ${P.withheld}`;
  }
  if (!isr) return;
  const c = isr;
  c.mark.replaceChildren();
  const g = el('g', { class: 'note' }, c.mark);
  if (P.gc < S.x0) {
    label(g, c.mL + 8, c.yAxis - 9, '← ' + P.g + (c.small ? '' : ', a la izquierda de esta escala'), { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': c.fs });
    return;
  }
  if (P.gc > S.x1) {
    label(g, c.W - c.mR - 8, c.yAxis - 9, P.g + (c.small ? '' : ', a la derecha de esta escala') + ' →', { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': c.fs });
    return;
  }
  const px = c.x(P.gc), py = c.y(P.netc);
  el('path', { d: `M${n1(px)} ${n1(py + 9)}V${c.yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.55, 'stroke-dasharray': '2 4', 'stroke-linecap': 'round' }, g);
  el('circle', { cx: n1(px), cy: n1(py), r: 9, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, g);
  el('circle', { cx: n1(px), cy: n1(py), r: 4.5, fill: INK }, g);
}
document.querySelectorAll('.preset-row[data-isr] .pill').forEach(b => b.addEventListener('click', () => { isrPick[b.parentNode.dataset.isr] = b.dataset.preset; paintIsr(); }));
document.querySelectorAll('#isr-mode button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.mode === isrMode) return;
  isrMode = b.dataset.mode;
  drawIsr();
  drawCanvasPaper();
}));

// ---- Hallazgo 4: RESICO, the rate applies to the whole revenue ------------------------------
let resicoTab = D.resico.initial;

function drawResico() {
  const V = D.resico.views[resicoTab];
  document.querySelectorAll('#resico-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === resicoTab));
  document.querySelectorAll('[data-resico]').forEach(n => { n.hidden = n.dataset.resico !== resicoTab; });
  $('#resico-title').textContent = V.title;
  $('#resico-callout').innerHTML = V.callout;
  $('#resico-chart svg').setAttribute('aria-label', V.aria);
  cliffChart($('#resico-chart'), V, { id: 'rs', seed: 213, mL: [58, 86], compact: true });
}
document.querySelectorAll('#resico-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === resicoTab) return;
  resicoTab = b.dataset.tab;
  drawResico();
  drawCanvasPaper();
}));

// ---- Hallazgos 5 and 6: bars on one peso scale and the 15-year step --------------------------
// Pastel segments over a stone track, a dashed reference amount and a bracket for the gap.
function barsChart(box, C, id) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, barH = small ? 24 : 32;
  const mL = 1, mR = small ? 6 : 22, mT = C.mark ? 36 : 8;
  const fs = small ? 11.5 : 12.5, fb = small ? 12.5 : 14;
  const wide = (str, size) => str.length * size * 0.56;
  const x = v => mL + v / C.max * (W - mL - mR);
  const line = (xx, yy, parts, size) => {
    const t = label(svg, xx, yy, '', { 'text-anchor': 'start', 'font-size': size });
    parts.forEach(([str, tint, bold], i) => {
      const span = el('tspan', { fill: tint ? TEXT[tint] : (bold ? INK : MUTED), 'font-weight': bold ? 600 : 400 }, t);
      if (i) span.setAttribute('dx', 7);
      span.textContent = str;
    });
  };
  let cursor = mT;
  const tops = C.rows.map(r => {
    const top = cursor + 26 + (r.gap || 0);
    cursor = top + barH + 8 + (small && r.mark ? 34 : 17) + (small ? 14 : 18);
    return top;
  });
  const yAxis = cursor - 4, H = yAxis + 34;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  // a reference shared by every row; with `under` it is drawn first, so bars and labels sit over it
  const drawMark = () => {
    const xm = x(C.mark.v), str = small ? C.mark.small : C.mark.text, half = wide(str, fs) / 2;
    el('path', { d: `M${n1(xm)} ${mT - 6}V${yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.6, 'stroke-dasharray': '4 4' }, svg);
    label(svg, clamp(xm, mL + half, W - mR - half), mT - 14, str, { fill: INK, 'font-weight': 600, 'font-size': fs });
  };
  if (C.mark && C.mark.under) drawMark();
  const tracks = el('g', { filter: 'url(#crayon)' }, svg);
  const o = { n: small ? 5 : 7, thick: barH - 7, w: small ? 2.6 : 3.2, len: small ? 9 : 12, gap: small ? 3 : 3.6, jit: small ? 1.5 : 2.1 };
  C.rows.forEach((r, i) => {
    const top = tops[i], mid = top + barH / 2, under = top + barH + 18;
    if (r.track) el('rect', { x: n1(x(0)), y: top, width: n1(x(r.track) - x(0)), height: barH, rx: 4, fill: TINT.stone[2], 'fill-opacity': 0.5 }, tracks);
    r.segs.forEach(([a, b, tint], k) => {
      const xa = x(a), xb = x(b);
      // an amount too small for dabs is drawn as a thin solid mark
      if (xb - xa < 6) { el('rect', { x: n1(xa), y: top + 2, width: n1(Math.max(2, xb - xa)), height: barH - 4, fill: TINT[tint][0] }, svg); return; }
      run(svg, `${id}-${i}-${k}`, C.seed + i * 20 + k * 7, xa, xb, () => mid, TINT[tint], o);
      if (k) el('path', { d: `M${n1(xa)} ${top - 3}V${top + barH + 3}`, stroke: PAPER, 'stroke-width': 3 }, svg);
    });
    line(x(0) + 1, top - 10, small ? r.title.slice(0, 2) : r.title, fb);
    if (r.below) line(x(0) + 1, under, small && r.below_small ? r.below_small : r.below, fs);
    if (r.mark) {
      const xm = x(r.mark.v);
      el('path', { d: `M${n1(xm)} ${top - 5}V${top + barH + 5}`, stroke: INK, 'stroke-opacity': 0.6, 'stroke-dasharray': '4 4' }, svg);
      if (small) label(svg, x(0) + 1, under + 17, r.mark.small, { 'text-anchor': 'start', 'font-size': fs });
      else {
        const right = xm + 8 + wide(r.mark.text, fs) < W - mR;
        label(svg, right ? xm + 8 : xm - 8, under, r.mark.text, { 'text-anchor': right ? 'start' : 'end', 'font-size': fs });
      }
    }
    if (r.after) label(svg, x(r.after.v) + 10, mid + 4.5, small ? r.after.small : r.after.text, { 'text-anchor': 'start', fill: TEXT[r.after.tint], 'font-weight': 600, 'font-size': fb });
    if (r.bracket) {
      const a = x(r.bracket.a) + 3, b = x(r.bracket.b) - 3;
      el('path', { d: `M${n1(a)} ${mid - 6}v12M${n1(a)} ${mid}H${n1(b)}M${n1(b)} ${mid - 6}v12`, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, svg);
      const str = small ? r.bracket.small : r.bracket.text, half = wide(str, fb) / 2;
      label(svg, clamp((a + b) / 2, mL + half, W - mR - half), under, str, { fill: INK, 'font-weight': 600, 'font-size': fb });
    }
  });
  if (C.mark && !C.mark.under) drawMark();
  const last = Math.floor(C.max / C.step);
  for (let i = 0; i <= last; i++) {
    const v = i * C.step;
    el('path', { d: `M${n1(x(v))} ${yAxis}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && (last - i) % 2) continue;
    label(svg, x(v), yAxis + 24, peso(v), { 'font-size': fs, 'text-anchor': v === C.max ? 'end' : (i ? 'middle' : 'start') });
  }
}

// Seniority premium on resignation: nothing for 14 years, then every year at once.
function stepChart(box, S) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 340 : 440;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 52 : 70, mR = small ? 6 : 22, mT = 26, mB = small ? 40 : 46, yAxis = H - mB;
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5, xEnd = S.years + 0.6;
  const x = t => mL + t / xEnd * (W - mL - mR);
  const y = c => mT + (S.y1 - c) / S.y1 * (yAxis - mT);
  const fmt = small ? c => '$' + Math.round(c / 1e5) + 'k' : peso;
  for (let v = 0; v <= S.y1; v += S.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v) label(svg, mL - 10, y(v) + 4, fmt(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  for (let t = 0; t <= S.years; t++) {
    el('path', { d: `M${n1(x(t))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && t % 5) continue;
    label(svg, x(t), yAxis + 27, t === S.years && !small ? t + ' años' : t, { 'font-size': fs });
  }
  const xC = x(S.cliff), y0 = y(0), s = strands(small);
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  el('rect', { x: n1(x(0)), y: mT, width: n1(xC - x(0)), height: n1(yAxis - mT), fill: TINT.ochre[2], 'fill-opacity': 0.24 }, wash);
  run(svg, 'liq-zero', 415, x(0), xC, () => y0 - 4, TINT.ochre, s);
  S.zones.forEach((z, zi) => {
    let risers = '';
    for (let yr = S.cliff; yr <= S.years; yr++) {
      const a = x(yr), b = x(Math.min(yr + 1, xEnd)), level = y(z.vals[yr]);
      run(svg, `liq-${zi}-${yr}`, 420 + zi * 100 + yr, a, b, () => level, TINT[z.tint], s);
      if (yr > S.cliff) risers += `M${n1(a)} ${n1(y(z.vals[yr - 1]))}V${n1(level)}`;
    }
    el('path', { d: risers, fill: 'none', stroke: TINT[z.tint][0], 'stroke-opacity': 0.55, 'stroke-width': 1.2 }, svg);
  });
  const tops = S.zones.map(z => y(z.vals[S.cliff])), yTop = Math.min(...tops);
  el('path', {
    d: `M${n1(xC)} ${n1(y0 - 7)}V${n1(yTop + 9)}M${n1(xC - 4.5)} ${n1(yTop + 15)}L${n1(xC)} ${n1(yTop + 8)}L${n1(xC + 4.5)} ${n1(yTop + 15)}`,
    fill: 'none', stroke: INK, 'stroke-width': 1.3, 'stroke-linejoin': 'round',
  }, svg);
  [y0, ...tops].forEach(cy => el('circle', { cx: n1(xC), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, svg));
  S.zones.forEach((z, zi) => label(svg, xC - 12, tops[zi] + 5, small ? z.jump : z.name + ': ' + z.jump, { 'text-anchor': 'end', fill: TEXT[z.tint], 'font-weight': 600, 'font-size': small ? 13 : 15.5 }));
  label(svg, xC - 12, Math.max(...tops) + 23, S.sub, { 'text-anchor': 'end', fill: INK, 'font-size': fs });
  const mid = (x(0) + xC) / 2;
  if (small) {
    label(svg, mid, y0 - 36, S.zero_small[0], { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
    label(svg, mid, y0 - 21, S.zero_small[1], { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, mid, y0 - 22, S.zero, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fb });
  }
}

let aguiTab = D.aguinaldo.initial;
function drawAgui() {
  const V = D.aguinaldo.views[aguiTab];
  document.querySelectorAll('#agui-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === aguiTab));
  document.querySelectorAll('[data-agui]').forEach(n => { n.hidden = n.dataset.agui !== aguiTab; });
  $('#agui-title').textContent = V.title;
  $('#agui-note').textContent = V.note;
  $('#agui-callout').innerHTML = V.callout;
  $('#agui-chart svg').setAttribute('aria-label', V.aria);
  barsChart($('#agui-chart'), Object.assign({ seed: V.seed }, V.chart), 'ag');
}
document.querySelectorAll('#agui-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === aguiTab) return;
  aguiTab = b.dataset.tab;
  drawAgui();
  drawCanvasPaper();
}));

let liqTab = D.liq.initial;
function drawLiq() {
  const V = D.liq.views[liqTab];
  document.querySelectorAll('#liq-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === liqTab));
  document.querySelectorAll('[data-liq]').forEach(n => { n.hidden = n.dataset.liq !== liqTab; });
  $('#liq-title').textContent = V.title;
  $('#liq-note').textContent = V.note;
  $('#liq-callout').innerHTML = V.callout;
  if (V.chart) {
    $('#liq-chart svg').setAttribute('aria-label', V.aria);
    stepChart($('#liq-chart'), V.chart);
  } else {
    V.charts.forEach((c, i) => {
      const box = $('#liq-bars-' + i);
      $('svg', box).setAttribute('aria-label', c.aria);
      barsChart(box, c, 'lq' + i);
    });
  }
}
document.querySelectorAll('#liq-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === liqTab) return;
  liqTab = b.dataset.tab;
  drawLiq();
  drawCanvasPaper();
}));

// ---- Abolished bodies still named in live articles ------------------------------------------
function drawOrgans() {
  const box = $('#org-chart'), svg = $('svg', box), rows = D.organs;
  const W = box.clientWidth, small = W < 640, rowH = small ? 46 : 34, barH = small ? 12 : 14;
  const H = rows.length * rowH + 4, fs = small ? 12.5 : 13, max = rows[0].n;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const wide = str => str.length * fs * 0.54;
  const xL = small ? 0 : 128, room = W - xL - 14;
  const trail = r => r.n + (r.full ? ' · ' + r.full : '');
  // widest scale at which every bar still leaves room for its count and full name
  let named = !small, scale = (room - 30) / max;
  if (named) {
    const fit = Math.min(...rows.map(r => (room - wide(trail(r))) / r.n));
    if (fit >= scale * 0.5) scale = Math.min(scale, fit); else named = false;
  }
  const o = { n: small ? 4 : 5, thick: barH - 4, w: small ? 2.5 : 3, len: small ? 8 : 11, gap: small ? 3 : 3.6, jit: small ? 1.4 : 1.9 };
  rows.forEach((r, i) => {
    const y0 = i * rowH, yBar = y0 + (small ? 31 : rowH / 2 + 2), xEnd = xL + r.n * scale;
    run(svg, 'org-' + i, 301 + i * 10, xL, xEnd, () => yBar, TINT.rose, o);
    const head = label(svg, 0, small ? y0 + 15 : yBar + 4.5, '', { 'text-anchor': 'start', 'font-size': fs });
    const add = (t, str, attrs) => { const span = el('tspan', attrs, t); span.textContent = str; };
    if (small) {
      const both = r.short + '  ' + r.full;
      if (r.full && wide(both) <= W) { add(head, r.short, { fill: INK, 'font-weight': 600 }); add(head, r.full, { fill: MUTED, dx: 7 }); }
      else add(head, r.full && wide(r.full) <= W ? r.full : r.short, { fill: INK, 'font-weight': 600 });
    } else {
      add(head, r.short, { fill: INK, 'font-weight': 600 });
    }
    const tail = label(svg, xEnd + 10, yBar + 4.5, '', { 'text-anchor': 'start', 'font-size': fs });
    add(tail, r.n, { fill: INK, 'font-weight': 600 });
    if (named && r.full) add(tail, r.full, { fill: MUTED, dx: 8 });
  });
}

// ---- Hallazgo 7: CPEUM art. 54, fraction V --------------------------------------------------
let reading = 'both';
let seats = null;

function drawSeats() {
  const box = $('#a54-chart'), svg = $('svg', box), A = D.a54;
  const W = box.clientWidth, small = W < 640, barH = small ? 26 : 34;
  const mL = 1, mR = small ? 6 : 22, mT = 34;
  const yA = mT + 34, yB = yA + barH + (small ? 66 : 72), H = yB + barH + 46;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const x = s => mL + s / A.chamber * (W - mL - mR);
  const fs = small ? 11.5 : 12.5, fb = small ? 12.5 : 14;
  const tracks = el('g', { filter: 'url(#crayon)' }, svg);
  [yA, yB].forEach(yy => el('rect', { x: n1(x(0)), y: yy, width: n1(x(A.chamber) - x(0)), height: barH, rx: 4, fill: TINT.stone[2], 'fill-opacity': 0.5 }, tracks));
  const o = { n: small ? 6 : 8, thick: barH - 7, w: small ? 2.6 : 3.2, len: small ? 9 : 12, gap: small ? 3 : 3.6, jit: small ? 1.5 : 2.1 };
  run(svg, 'a54-a', 54, x(0), x(A.seats), () => yA + barH / 2, TINT.blue, o);
  run(svg, 'a54-b', 64, x(0), x(A.cap), () => yB + barH / 2, TINT.ochre, o);
  let acc = 0;
  A.parties.forEach((pt, i) => {
    const a = acc; acc += pt.seats;
    if (i) el('path', { d: `M${n1(x(a))} ${yA - 3}V${yA + barH + 3}`, stroke: PAPER, 'stroke-width': 3 }, svg);
    label(svg, (x(a) + x(acc)) / 2, yA + barH + 18, (small || i ? '' : 'Partido ') + pt.name + (small ? ' ' : ' · ') + pt.seats, { 'font-size': small ? 11 : fs });
  });
  const title = (yy, n, name, more, tint) => {
    const t = label(svg, x(0) + 1, yy - 11, '', { 'text-anchor': 'start', 'font-size': fb });
    const add = (str, attrs) => { const s = el('tspan', attrs, t); s.textContent = str; };
    add(n + ' curules', { fill: INK, 'font-weight': 600 });
    add(name, { fill: tint, 'font-weight': 600, dx: 7 });
    if (!small) add(more, { fill: MUTED, dx: 7 });
  };
  title(yA, A.seats, 'Lectura por partido individual', `tres registros, hasta +8% cada uno`, TEXT.blue);
  title(yB, A.cap, 'Lectura por coalición', `un solo tope de +8% para el bloque`, TEXT.ochre);
  const veils = [yA, yB].map(yy => el('rect', { class: 'veil', x: 0, y: yy - 30, width: W, height: barH + (yy === yA ? 56 : 36), fill: PAPER, opacity: 0 }, svg));
  const xQ = x(A.two_thirds), yAxis = yB + barH + 8;
  el('path', { d: `M${n1(xQ)} ${mT - 6}V${yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.6, 'stroke-dasharray': '4 4' }, svg);
  const q = small ? A.two_thirds + ' · dos tercios' : A.two_thirds + ' curules: dos tercios de la Cámara';
  label(svg, clamp(xQ, q.length * 3.5, W - mR - q.length * 3.5), mT - 14, q, { fill: INK, 'font-weight': 600, 'font-size': fs });
  for (let s = 0; s <= A.chamber; s += 100) {
    el('path', { d: `M${n1(x(s))} ${yAxis}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    label(svg, x(s), yAxis + 24, s === A.chamber && !small ? s + ' curules' : s, { 'font-size': fs, 'text-anchor': s === A.chamber ? 'end' : (s ? 'middle' : 'start') });
  }
  seats = { x, yB, barH, veils, fb, small, notes: el('g', {}, svg) };
  paintSeats();
}

function paintSeats() {
  const A = D.a54, P = A.parties;
  document.querySelectorAll('#a54-pills .pill').forEach(b => b.setAttribute('aria-pressed', b.dataset.reading === reading));
  $('#a54-note').textContent = reading === 'party'
    ? `Cada partido tiene su propio tope: ${P.map(p => p.cap).join(', ').replace(/, (\d+)$/, ' y $1')} curules. Los tres lo cumplen con ${P.map(p => p.seats).join(', ').replace(/, (\d+)$/, ' y $1')}, que suman ${A.seats}.`
    : reading === 'coalition'
      ? `Un solo tope para el bloque: ${A.pct}% de ${A.chamber} curules más ${A.margin} da ${A.cap}, ${A.gap} menos que los dos tercios.`
      : `Con la misma votación, una lectura permite ${A.seats} curules y la otra ${A.cap}. Entre ambas queda el umbral de dos tercios.`;
  if (!seats) return;
  const c = seats;
  c.veils[0].setAttribute('opacity', reading === 'coalition' ? 0.62 : 0);
  c.veils[1].setAttribute('opacity', reading === 'party' ? 0.62 : 0);
  c.notes.replaceChildren();
  if (reading === 'party') return;
  const g = el('g', { class: 'note' }, c.notes);
  const a = c.x(A.cap) + 3, b = c.x(A.two_thirds) - 3, yy = c.yB + c.barH / 2;
  el('path', { d: `M${n1(a)} ${yy - 6}v12M${n1(a)} ${yy}H${n1(b)}M${n1(b)} ${yy - 6}v12`, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, g);
  const wide = !c.small;
  const str = reading === 'both'
    ? `+${A.gap} curules` + (wide ? ' en la lectura por partido' : '')
    : `faltan ${A.gap}` + (wide ? ' para los dos tercios' : '');
  label(g, b + 12, yy + 5, str, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': c.fb });
}
document.querySelectorAll('#a54-pills .pill').forEach(b => b.addEventListener('click', () => { reading = b.dataset.reading; paintSeats(); }));

// ---- Hallazgo 8: CFF art. 81 waffle ---------------------------------------------------------
let fraction = 'XV';
const TILE = {
  active: { tint: TINT.sage, text: '#27311A' },
  repealed: { tint: TINT.stone, text: '#5E5D57' },
  orphan: { tint: TINT.rose, text: INK },
};

function drawWaffle() {
  const box = $('#waffle'), svg = $('svg', box);
  const W = box.clientWidth, cols = W >= 440 ? 8 : 6, gap = W >= 440 ? 11 : 8;
  const size = Math.min(58, (W - gap * (cols - 1)) / cols);
  const rows = Math.ceil(D.tiles.length / cols), H = rows * size + (rows - 1) * gap;
  const width = cols * size + (cols - 1) * gap;
  svg.setAttribute('viewBox', `-4 -4 ${width + 8} ${H + 8}`);
  svg.setAttribute('width', width + 8);
  svg.setAttribute('height', H + 8);
  svg.replaceChildren();
  const fills = el('g', { filter: 'url(#crayon)' }, svg), r = prng(81);
  D.tiles.forEach((t, i) => {
    const x = (i % cols) * (size + gap), y = Math.floor(i / cols) * (size + gap);
    const st = TILE[t.s], j = () => (r() - 0.5) * 2.4;
    const cx = x + size / 2, cy = y + size / 2;
    el('rect', {
      x: n1(x + j()), y: n1(y + j()), width: n1(size + j()), height: n1(size + j()), rx: 4.5,
      fill: st.tint[t.s === 'orphan' ? 1 : Math.floor(r() * 2)], 'fill-opacity': t.s === 'active' ? n1(0.66 + 0.3 * r()) : 0.97,
      transform: `rotate(${n1((r() - 0.5) * 3)} ${n1(cx)} ${n1(cy)})`,
    }, fills);
    const g = el('g', { class: 'tile', tabindex: 0, role: 'button', 'aria-pressed': t.m === fraction, 'aria-label': 'Fracción ' + t.m + ', ' + tileStatus(t).s }, svg);
    el('rect', { x, y, width: size, height: size, fill: 'transparent' }, g);
    el('rect', { class: 'ring', x: x - 3.5, y: y - 3.5, width: size + 7, height: size + 7, rx: 8 }, g);
    const text = el('text', { x: n1(cx), y: n1(cy + 4.5), fill: st.text, 'font-weight': t.s === 'orphan' ? 600 : 400 }, g);
    text.textContent = t.m;
    const fit = (size - 6) / (t.m.length * 0.69);
    if (fit < 13) text.setAttribute('font-size', n1(Math.max(9, fit)));
    const pick = () => { fraction = t.m; svg.querySelectorAll('.tile').forEach(n => n.setAttribute('aria-pressed', n === g)); paintInspector(); };
    g.addEventListener('click', pick);
    g.addEventListener('keydown', e => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); pick(); } });
  });
}

function tileStatus(t) {
  if (t.s === 'orphan') return { dab: 'rose', s: `Derogada el ${D.repeal_date}. Su multa sigue en el artículo 82.` };
  if (t.s === 'repealed') return { dab: 'stone', s: 'Derogada. El artículo 82 ya no prevé multa para ella.' };
  return { dab: 'sage', s: 'Infracción vigente, con multa en el artículo 82.' };
}

function paintInspector() {
  const t = D.tiles.find(x => x.m === fraction), st = tileStatus(t), o = D.orphans[t.m];
  let more = '';
  if (o) {
    more = `<p class="v">${o.lo} a ${o.hi}<small>MXN</small></p>
      <p class="d">Multa vigente en ${D.rmf_year} por una infracción que ya no existe en el artículo 81.</p>`;
  } else if (t.s === 'active') {
    more = `<p class="d">El artículo 82 le asigna ${t.n === 1 ? 'un rango de multa' : t.n + ' rangos de multa'}.</p>`;
  }
  $('#inspect').innerHTML = `<p class="k"><i class="dab ${st.dab}"></i>Artículo 81, fracción ${t.m}</p><p class="s">${st.s}</p>${more}`;
}

// ---- Apartado especial: the «error de salto» and jurisprudence against the literal text -------
// Drops of very different sizes on one logarithmic peso scale that starts at one centavo.
function drawSalto() {
  const box = $('#salto-chart'), svg = $('svg', box), S = D.frontera.salto;
  const W = box.clientWidth, small = W < 640, barH = small ? 16 : 20;
  const fs = small ? 11.5 : 12.5, fb = small ? 12.5 : 14, fv = small ? 13.5 : 15.5;
  const wide = (str, size) => str.length * size * 0.56;
  const mL = 1, mR = Math.ceil(wide(S.rows[S.rows.length - 1].value, fv)) + (small ? 14 : 24);
  const x = c => mL + Math.log10(c) * 10 / S.log_tenths * (W - mL - mR);
  let cursor = 2;
  const heads = [], tops = S.rows.map(r => {
    if (r.group) { cursor += cursor > 2 ? 18 : 0; heads.push(cursor + 13); cursor += 28; } else heads.push(0);
    const top = cursor + 24;
    cursor = top + barH + 8 + 17 + (small ? 12 : 16);
    return top;
  });
  const yAxis = cursor - 4, H = yAxis + 34;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  S.ticks.forEach(t => {
    const xt = x(Math.pow(10, t.k));
    el('path', { d: `M${n1(xt)} ${tops[0] - 4}V${yAxis}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    el('path', { d: `M${n1(xt)} ${yAxis}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && t.k % 2) return;
    label(svg, xt, yAxis + 24, t.text, { 'font-size': fs, 'text-anchor': t.k ? 'middle' : 'start' });
  });
  const o = { n: small ? 4 : 5, thick: barH - 6, w: small ? 2.5 : 3, len: small ? 8 : 11, gap: small ? 3 : 3.6, jit: small ? 1.4 : 1.9 };
  const line = (xx, yy, parts, size) => {
    const t = label(svg, xx, yy, '', { 'text-anchor': 'start', 'font-size': size });
    parts.forEach(([str, bold], i) => {
      const span = el('tspan', { fill: bold ? INK : MUTED, 'font-weight': bold ? 600 : 400 }, t);
      if (i) span.setAttribute('dx', 8);
      span.textContent = str;
    });
  };
  S.rows.forEach((r, i) => {
    const top = tops[i], mid = top + barH / 2, under = top + barH + 18;
    if (r.group) {
      const tint = r.group.tint;
      label(svg, mL, heads[i], small ? r.group.small : r.group.text, { 'text-anchor': 'start', fill: TEXT[tint], 'font-weight': 600, 'font-size': fs });
      el('path', { d: `M${mL} ${heads[i] + 8}H${W}`, stroke: TINT[tint][0], 'stroke-opacity': 0.55 }, svg);
    }
    line(mL, top - 9, small ? [[r.name, true]] : [[r.name, true], [r.witness, false]], fb);
    const xa = x(1), xb = x(r.drop);
    // one centavo has no length on this scale: a thin solid mark instead of dabs
    if (xb - xa < 6) el('rect', { x: n1(xa), y: top + 1, width: 3, height: barH - 2, rx: 1, fill: TINT.rose[0] }, svg);
    else run(svg, 'salto-' + i, 510 + i * 20, xa, xb, () => mid, TINT.rose, o);
    label(svg, Math.max(xb, xa + 3) + 9, mid + 5, r.value, { 'text-anchor': 'start', fill: TEXT.rose, 'font-weight': 600, 'font-size': fv });
    if (!r.steps) { line(mL, under, [[small ? r.witness_small : r.design, false]], fs); return; }
    // the changes of bracket of the tariff, one tile each
    const ts = small ? 11 : 12, pitch = ts + 3, ty = under - ts + 2;
    for (let k = 0; k < r.steps.n; k++) {
      const tx = mL + k * pitch, bad = k === r.steps.bad;
      el('rect', { x: n1(tx), y: ty, width: ts, height: ts, rx: 2.5, fill: bad ? TINT.rose[1] : TINT.sage[1] }, svg);
      el('path', {
        d: bad ? `M${n1(tx + 3)} ${ty + ts / 2}h${ts - 6}` : `M${n1(tx + 2.8)} ${n1(ty + ts / 2 + 0.4)}l2.3 2.4l4 -5`,
        fill: 'none', stroke: PAPER, 'stroke-width': 1.5, 'stroke-linecap': 'round', 'stroke-linejoin': 'round',
      }, svg);
    }
    line(mL + r.steps.n * pitch + 5, under, [[small ? r.steps.small : r.steps.text, false]], fs);
  });
}

// Accumulated back pay by months of trial under three rules: a dashed straight line without the cap,
// a rose stream for monthly compounding and a sage stream for simple interest.
function interesChart(box, C) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 340 : 440;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 44 : 84, mR = small ? 8 : 24, mT = 26, mB = small ? 40 : 46, yAxis = H - mB;
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5;
  const x = m => mL + (m - C.m0) / (C.m1 - C.m0) * (W - mL - mR);
  const y = c => mT + (C.y1 - c) / C.y1 * (yAxis - mT);
  const at = (series, m) => series[m - C.m0];
  const fmt = small ? c => '$' + c / 1e8 + 'M' : peso;
  for (let v = 0; v <= C.y1; v += C.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v) label(svg, mL - 10, y(v) + 4, fmt(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  for (let m = C.m0, i = 0; m <= C.m1; m += C.mstep, i++) {
    el('path', { d: `M${n1(x(m))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && i % 2) continue;
    const first = m === C.m0, last = m === C.m1;
    label(svg, x(m), yAxis + 27, first && !small ? 'mes ' + m : (last && !small ? m + ' meses' : m), { 'font-size': fs, 'text-anchor': first ? 'start' : (last ? 'end' : 'middle') });
  }
  // month-by-month values, joined by straight segments
  const curve = series => px => {
    const t = clamp((px - mL) / (W - mL - mR), 0, 1) * (C.m1 - C.m0), i = Math.min(Math.floor(t), series.length - 2);
    return y(series[i] + (series[i + 1] - series[i]) * (t - i));
  };
  el('path', {
    d: `M${n1(x(C.m0))} ${n1(y(C.uncapped[0]))}L${n1(x(C.m1))} ${n1(y(at(C.uncapped, C.m1)))}`,
    fill: 'none', stroke: MUTED, 'stroke-width': 1.5, 'stroke-dasharray': '6 5',
  }, svg);
  const s = strands(small);
  run(svg, 'jl-simple', 571, x(C.m0), x(C.m1), curve(C.simple), TINT.sage, s);
  run(svg, 'jl-compound', 581, x(C.m0), x(C.m1), curve(C.compound), TINT.rose, s);
  const x5 = x(C.five.m), yS = y(at(C.simple, C.five.m)), yC = y(at(C.compound, C.five.m));
  el('path', { d: `M${n1(x5 - 5)} ${n1(yC)}h10M${n1(x5)} ${n1(yC)}V${n1(yS)}M${n1(x5 - 5)} ${n1(yS)}h10`, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, svg);
  label(svg, x5, yS + (small ? 25 : 28), small ? C.five.small : C.five.text, { fill: INK, 'font-weight': 600, 'font-size': fb });
  const xk = x(C.cross.m), yk = y(at(C.compound, C.cross.m));
  el('circle', { cx: n1(xk), cy: n1(yk), r: 8, fill: 'none', stroke: INK, 'stroke-width': 1.3 }, svg);
  if (small) {
    label(svg, xk - 4, yk - 29, C.cross.small[0], { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fs });
    label(svg, xk - 4, yk - 15, C.cross.small[1], { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, xk - 13, yk - 27, C.cross.text, { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fb });
    label(svg, xk - 13, yk - 10, C.cross.sub, { 'text-anchor': 'end', 'font-size': fs });
    const mu = 76, yEnd = y(at(C.simple, C.m1));
    label(svg, x(mu) - 8, y(at(C.uncapped, mu)) - 12, C.names.uncapped, { 'text-anchor': 'end', 'font-size': fs });
    label(svg, x(C.m1), yEnd - 24, C.names.compound, { 'text-anchor': 'end', fill: TEXT.rose, 'font-weight': 600, 'font-size': fs });
    label(svg, x(C.m1), yEnd + 50, C.names.simple, { 'text-anchor': 'end', fill: TEXT.sage, 'font-weight': 600, 'font-size': fs });
  }
  return { x, y, at, yAxis, mark: el('g', {}, svg) };
}

let jurisTab = D.frontera.juris.initial, jurisPick = D.frontera.juris.pick, juris = null;
function drawJuris() {
  const V = D.frontera.juris.views[jurisTab];
  document.querySelectorAll('#juris-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === jurisTab));
  document.querySelectorAll('[data-juris]').forEach(n => { n.hidden = n.dataset.juris !== jurisTab; });
  $('#juris-title').textContent = V.title;
  $('#juris-note').textContent = V.note;
  $('#juris-callout').innerHTML = V.callout;
  if (jurisTab === 'interes') {
    $('#juris-chart svg').setAttribute('aria-label', V.aria);
    juris = interesChart($('#juris-chart'), V.chart);
  } else {
    juris = null;
    $('#juris-bars svg').setAttribute('aria-label', V.aria);
    barsChart($('#juris-bars'), V.chart, 'ji');
  }
  paintJuris();
}
function paintJuris() {
  const V = D.frontera.juris.views.interes, P = V.picks[jurisPick], C = V.chart;
  document.querySelectorAll('#juris-pills .pill').forEach(b => b.setAttribute('aria-pressed', b.dataset.pick === jurisPick));
  $('#jl-u').textContent = P.uncapped;
  $('#jl-c').textContent = P.compound;
  $('#jl-s').textContent = P.simple;
  $('#jl-g').textContent = P.gap;
  $('#jl-gu').textContent = P.gap_u;
  if (!juris) return;
  const c = juris, px = c.x(P.m), ys = [C.uncapped, C.compound, C.simple].map(series => c.y(c.at(series, P.m)));
  c.mark.replaceChildren();
  const g = el('g', { class: 'note' }, c.mark);
  el('path', { d: `M${n1(px)} ${n1(Math.min(...ys))}V${c.yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.55, 'stroke-dasharray': '2 4', 'stroke-linecap': 'round' }, g);
  ys.forEach(cy => el('circle', { cx: n1(px), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, g));
}
document.querySelectorAll('#juris-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === jurisTab) return;
  jurisTab = b.dataset.tab;
  drawJuris();
  drawCanvasPaper();
}));
document.querySelectorAll('#juris-pills .pill').forEach(b => b.addEventListener('click', () => { jurisPick = b.dataset.pick; paintJuris(); }));

// ---- Apartado especial, bloque D: the pending bill as paired bars, and two replays as cards ----
let linterTab = D.frontera.linter.initial;
function drawLinter() {
  const V = D.frontera.linter.views[linterTab];
  document.querySelectorAll('#linter-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === linterTab));
  document.querySelectorAll('[data-linter]').forEach(n => { n.hidden = n.dataset.linter !== linterTab; });
  $('#linter-title').textContent = V.title;
  $('#linter-note').textContent = V.note;
  $('#linter-callout').innerHTML = V.callout;
  if (!V.chart) return;
  $('#linter-chart svg').setAttribute('aria-label', V.aria);
  barsChart($('#linter-chart'), Object.assign({ seed: V.seed }, V.chart), 'bl');
}
document.querySelectorAll('#linter-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === linterTab) return;
  linterTab = b.dataset.tab;
  drawLinter();
  drawCanvasPaper();
}));

// ---- Hallazgo 9: employer pension quotas by band, and the cap on personal deductions ----------
// The eight bands of LSS art. 168 on one scale of daily salary base: hatched where no salary from the
// minimum wage up can land, a dashed tariff nobody pays and a sage stream from the first reachable band.
function ceavChart(box, C, S, zone, year) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 360 : 460;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 52 : 70, mR = small ? 6 : 22, mT = 26, mB = small ? 40 : 46, yAxis = H - mB;
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5;
  const x = c => mL + (c - C.x0) / (C.x1 - C.x0) * (W - mL - mR);
  const y = c => mT + (C.y1 - c) / C.y1 * (yAxis - mT);
  const Z = C.zones[zone], rates = C.rates[year];
  const cost = (b, c) => 30 * c * rates[b] / 100000;
  // band b (rows 2 to 8 of the table) spans edges[b - 1] to edges[b]
  const edges = [C.x0, ...C.bounds, C.x1];
  const pat = el('pattern', { id: 'pen-hatch', width: 9, height: 9, patternUnits: 'userSpaceOnUse', patternTransform: 'rotate(38)' }, el('defs', {}, svg));
  el('rect', { width: 9, height: 9, fill: TINT.rose[2], 'fill-opacity': 0.14 }, pat);
  el('path', { d: 'M1 0V9', stroke: TINT.rose[1], 'stroke-opacity': 0.5, 'stroke-width': 1.5 }, pat);
  for (let v = 0; v <= C.y1; v += C.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v) label(svg, mL - 10, y(v) + 4, peso(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  for (let b = 1; b <= 7; b++) {
    const a = x(edges[b - 1]), e = x(edges[b]), dead = Z.dead.includes(b);
    if (dead) el('rect', { x: n1(a), y: mT, width: n1(e - a), height: n1(yAxis - mT), fill: 'url(#pen-hatch)' }, wash);
    if (b > 1) el('path', { d: `M${n1(a)} ${mT}V${yAxis}`, stroke: INK, 'stroke-opacity': 0.24, 'stroke-dasharray': '1 5', 'stroke-linecap': 'round' }, svg);
    label(svg, (a + e) / 2, mT + 15, small ? b + 1 : 'Banda ' + (b + 1), { fill: dead ? TEXT.rose : INK, 'font-weight': 600, 'font-size': fs });
    if (dead && !small) label(svg, (a + e) / 2, mT + 31, 'inalcanzable', { fill: TEXT.rose, 'font-size': fs });
  }
  C.bounds.forEach((v, i) => {
    el('path', { d: `M${n1(x(v))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    label(svg, x(v), yAxis + 27, small && i < C.bounds.length - 1 ? C.ticks[i] : C.ticks[i] + ' UMA', { 'font-size': fs });
  });
  let ghost = '';
  for (let b = 1; b <= 7; b++) {
    const a = edges[b - 1], e = Math.min(edges[b], Z.sbc0);
    if (e > a) ghost += `M${n1(x(a))} ${n1(y(cost(b, a)))}L${n1(x(e))} ${n1(y(cost(b, e)))}`;
  }
  el('path', { d: ghost, fill: 'none', stroke: MUTED, 'stroke-width': 1.5, 'stroke-dasharray': '6 5' }, svg);
  const xW = x(Z.wage);
  el('path', { d: `M${n1(xW)} ${mT + (small ? 24 : 40)}V${yAxis}`, stroke: INK, 'stroke-opacity': 0.5, 'stroke-dasharray': '4 4' }, svg);
  const s = strands(small);
  for (let b = Z.land; b <= 7; b++) {
    const a = Math.max(edges[b - 1], Z.sbc1), e = edges[b];
    if (e <= a) continue;
    const xa = x(a), xe = x(e), ya = y(cost(b, a)), ye = y(cost(b, e));
    run(svg, 'pen-run-' + b, 900 + b * 7, xa, xe, px => ya + (ye - ya) * (px - xa) / (xe - xa), TINT.sage, s);
  }
  // the two cliffs: one centavo above the minimum wage, and one centavo above 4 UMA
  const xJ = x(Z.sbc0), y0 = y(S.c0), y1 = y(S.c1), xU = x(C.bounds[C.bounds.length - 1]), yA = y(S.u0), yB = y(S.u1);
  el('path', {
    d: `M${n1(xJ)} ${n1(y0 - 7)}V${n1(y1 + 9)}M${n1(xJ - 4.5)} ${n1(y1 + 15)}L${n1(xJ)} ${n1(y1 + 8)}L${n1(xJ + 4.5)} ${n1(y1 + 15)}`,
    fill: 'none', stroke: INK, 'stroke-width': 1.3, 'stroke-linejoin': 'round',
  }, svg);
  el('path', { d: `M${n1(xU)} ${n1(yA - 6)}V${n1(yB + 6)}`, fill: 'none', stroke: INK, 'stroke-width': 1.3 }, svg);
  [[xJ, y0], [xJ, y1], [xU, yA], [xU, yB]].forEach(([cx, cy]) => el('circle', { cx: n1(cx), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, svg));
  label(svg, xJ - 12, (y0 + y1) / 2 + 5, small ? S.jump_small : S.jump_label, { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': small ? 13 : 15.5 });
  label(svg, xJ - 12, y0 + 21, small ? S.min_small : S.min_label, { 'text-anchor': 'end', fill: TEXT.sage, 'font-weight': 600, 'font-size': fs });
  label(svg, xU - 10, yB - 11, small ? S.uma_small : S.uma_label, { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fb });
  label(svg, xW - 8, yAxis - 9, small ? S.wage_small : S.wage_label, { 'text-anchor': 'end', fill: INK, 'font-size': fs });
}

// LISR art. 151: the cap follows 15% of income until it meets five yearly UMA and stays flat; a dashed
// ceiling shows the same five units in minimum wages.
function lisrChart(box, C) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 340 : 440;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 46 : 84, mR = small ? 8 : 24, mT = 26, mB = small ? 40 : 46, yAxis = H - mB;
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5, L = C.labels;
  const x = c => mL + (c - C.x0) / (C.x1 - C.x0) * (W - mL - mR);
  const y = c => mT + (C.y1 - c) / C.y1 * (yAxis - mT);
  const fmtY = small ? c => '$' + c / 1e5 + 'k' : peso, fmtX = small ? c => '$' + c / 1e8 + 'M' : peso;
  for (let v = 0; v <= C.y1; v += C.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v) label(svg, mL - 10, y(v) + 4, fmtY(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  const last = Math.round((C.x1 - C.x0) / C.xstep);
  for (let i = 0; i <= last; i++) {
    const v = C.x0 + i * C.xstep;
    el('path', { d: `M${n1(x(v))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && i % 2) continue;
    label(svg, x(v), yAxis + 27, fmtX(v), { 'font-size': fs, 'text-anchor': i === last ? 'end' : (i === 0 ? 'start' : 'middle') });
  }
  const slope = c => y(15 * c / 100);
  const xA = x(C.x0), xK = x(C.cross), xE = x(C.x1), yCap = y(C.cap), ySmg = y(C.smg_cap), yA = slope(C.x0), yE = slope(C.x1);
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  el('path', { d: `M${n1(xK)} ${n1(yCap)}L${n1(xE)} ${n1(yE)}V${n1(yCap)}Z`, fill: TINT.ochre[1], 'fill-opacity': 0.34 }, wash);
  el('path', { d: `M${n1(xK)} ${n1(yCap)}L${n1(xE)} ${n1(yE)}`, fill: 'none', stroke: MUTED, 'stroke-width': 1.5, 'stroke-dasharray': '6 5' }, svg);
  el('path', { d: `M${mL} ${n1(ySmg)}H${W - mR}`, fill: 'none', stroke: MUTED, 'stroke-width': 1.5, 'stroke-dasharray': '6 5' }, svg);
  const s = strands(small);
  run(svg, 'pen-slope', 961, xA, xK, px => yA + (yCap - yA) * (px - xA) / (xK - xA), TINT.sage, s);
  run(svg, 'pen-flat', 971, xK, xE, () => yCap, TINT.sage, s);
  el('circle', { cx: n1(xK), cy: n1(yCap), r: 8, fill: 'none', stroke: INK, 'stroke-width': 1.3 }, svg);
  // the distance between the two ceilings, bracketed at the right edge
  const xG = xE - (small ? 3 : 6);
  el('path', { d: `M${n1(xG - 5)} ${n1(ySmg + 5)}h10M${n1(xG)} ${n1(ySmg + 5)}V${n1(yCap - 9)}M${n1(xG - 5)} ${n1(yCap - 9)}h10`, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, svg);
  label(svg, xG - 11, (ySmg + yE) / 2 + 2, small ? L.gap_small : L.gap, { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': small ? 13 : 15.5 });
  label(svg, mL + 8, ySmg - 10, small ? L.smg_small : L.smg, { 'text-anchor': 'start', fill: INK, 'font-size': fs });
  label(svg, xE, yCap + (small ? 24 : 27), small ? L.cap_small : L.cap, { 'text-anchor': 'end', fill: TEXT.sage, 'font-weight': 600, 'font-size': fb });
  if (small) {
    label(svg, xK - 6, yCap - 30, L.cross_small[0], { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fs });
    label(svg, xK - 6, yCap - 16, L.cross_small[1], { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, xK - 13, yCap - 29, L.cross, { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fb });
    label(svg, xK - 13, yCap - 12, L.cross_sub, { 'text-anchor': 'end', 'font-size': fs });
    const xs = x(C.x0 + C.xstep * 1.2);
    label(svg, xs + 14, yA + (yCap - yA) * (xs - xA) / (xK - xA) + 24, L.slope, { 'text-anchor': 'start', fill: TEXT.sage, 'font-weight': 600, 'font-size': fs });
  }
  return { x, y, yAxis, mark: el('g', {}, svg) };
}

let penTab = D.pen.initial, penYear = D.pen.year, penZone = D.pen.zone, penPick = D.pen.pick, pen = null;
const press = (sel, key, value) => document.querySelectorAll(sel).forEach(b => b.setAttribute('aria-pressed', b.dataset[key] === value));
function drawPen() {
  const P = D.pen, V = P.views[penTab];
  press('#pen-tabs button', 'tab', penTab);
  document.querySelectorAll('[data-pen]').forEach(n => { n.hidden = n.dataset.pen !== penTab; });
  $('#pen-note').textContent = V.note;
  if (penTab === 'ceav') {
    const S = P.ceav.cells[penYear + '|' + penZone];
    press('#pen-year button', 'ceav', penYear);
    press('#pen-zone button', 'zone', penZone);
    $('#pen-title').textContent = S.title;
    $('#pen-callout').innerHTML = S.callout;
    $('#pen-chart svg').setAttribute('aria-label', S.aria);
    pen = null;
    ceavChart($('#pen-chart'), P.ceav, S, penZone, penYear);
    $('#pen-bands').replaceChildren(...S.bands.map(b => {
      const li = document.createElement('li');
      li.className = b.state;
      [['b', b.n + ' · ' + b.name], ['span', b.rate], ['em', b.status]].forEach(([tag, text]) => { li.appendChild(document.createElement(tag)).textContent = text; });
      return li;
    }));
    ['min', 'plus', 'jump', 'uma4'].forEach(k => {
      $('#pen-' + k).textContent = S[k];
      $('#pen-' + k + '-u').textContent = S[k + '_u'];
    });
  } else {
    $('#pen-title').textContent = V.title;
    $('#pen-callout').innerHTML = V.callout;
    $('#pen-curve svg').setAttribute('aria-label', V.aria);
    pen = lisrChart($('#pen-curve'), P.lisr);
    paintPen();
  }
}
function paintPen() {
  const P = D.pen.lisr.picks[penPick];
  press('#pen-pills .pill', 'pick', penPick);
  $('#pen-income').textContent = P.income;
  $('#pen-pct').textContent = P.pct;
  $('#pen-cap').textContent = P.cap;
  $('#pen-cap-u').textContent = P.cap_u;
  $('#pen-smg').textContent = P.smg;
  $('#pen-smg-u').textContent = P.smg_u;
  if (!pen) return;
  const px = pen.x(P.g), ys = [...new Set([P.alt, P.max])].map(pen.y);
  pen.mark.replaceChildren();
  const g = el('g', { class: 'note' }, pen.mark);
  el('path', { d: `M${n1(px)} ${n1(Math.min(...ys))}V${pen.yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.55, 'stroke-dasharray': '2 4', 'stroke-linecap': 'round' }, g);
  ys.forEach(cy => el('circle', { cx: n1(px), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, g));
}
document.querySelectorAll('#pen-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === penTab) return;
  penTab = b.dataset.tab;
  drawPen();
  drawCanvasPaper();
}));
document.querySelectorAll('#pen-year button').forEach(b => b.addEventListener('click', () => { penYear = b.dataset.ceav; drawPen(); drawCanvasPaper(); }));
document.querySelectorAll('#pen-zone button').forEach(b => b.addEventListener('click', () => { penZone = b.dataset.zone; drawPen(); drawCanvasPaper(); }));
document.querySelectorAll('#pen-pills .pill').forEach(b => b.addEventListener('click', () => { penPick = b.dataset.pick; paintPen(); }));

// ---- Propuestas de ley: current law and the Lean-checked option on one peso scale ------------
let baTab = D.parches.initial;

function drawBa() {
  const V = D.parches.views[baTab], box = $('#ba-chart'), L = V.labels;
  document.querySelectorAll('#ba-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === baTab));
  document.querySelectorAll('[data-ba]').forEach(n => { n.hidden = n.dataset.ba !== baTab; });
  $('#ba-title').textContent = V.title;
  $('#ba-note').textContent = V.note;
  $('#ba-callout').innerHTML = V.callout;
  $('svg', box).setAttribute('aria-label', V.aria);
  const f = frame(box, V, { mL: V.mL, compact: V.compact }), { svg, small, mT, fs, fb } = f;
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  const z = deadZone(f, wash, V.top, V.bottom, V.be), s = strands(small);
  V.runs.forEach((r, i) => run(svg, 'ba-' + i, 431 + i * 10, f.x(r.a.g), f.x(r.b.g), between(f, r.a, r.b), TINT[r.tint], s));
  // the proposal is the only ruled line on the page: dashed blue over a paper halo, never a crayon stream
  const d = V.prop.map((p, i) => (i ? 'L' : 'M') + n1(f.x(p.g)) + ' ' + n1(f.y(p.net))).join('');
  el('path', { d, fill: 'none', stroke: PAPER, 'stroke-width': small ? 6 : 7, 'stroke-opacity': 0.82, 'stroke-linejoin': 'round' }, svg);
  el('path', { class: 'ba-prop', d, fill: 'none', stroke: PROP, 'stroke-width': small ? 2.6 : 3, 'stroke-dasharray': '7 5', 'stroke-linejoin': 'round' }, svg);
  dropMarks(f, z);
  // every label sits below and right, or above and left, of a rising line: clear of both curves
  label(svg, z.xT + 11, z.yBot + 21, L.drop, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': small ? 13 : 15.5 });
  const mid = (z.xT + z.xB) / 2;
  if (small) {
    label(svg, mid, mT + 15, 'Zona muerta', { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
    label(svg, mid, mT + 30, L.dead_short, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, mid, mT + 17, L.dead, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fb });
  }
  if (V.join) {
    const xj = f.x(V.join.g), yj = f.y(V.join.net);
    el('circle', { cx: n1(xj), cy: n1(yj), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, svg);
    label(svg, xj - 11, yj - 13, small ? L.join_short : L.join, { 'text-anchor': 'end', fill: PROP, 'font-weight': 600, 'font-size': fb });
  }
}
document.querySelectorAll('#ba-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === baTab) return;
  baTab = b.dataset.tab;
  drawBa();
  drawCanvasPaper();
}));

// The directory: a law filter and a type filter that compose; a law group with no card left is hidden.
(function () {
  const pick = { law: 'all', tier: 'all' };
  const cards = [...document.querySelectorAll('#prop-groups .prop')], groups = [...document.querySelectorAll('#prop-groups .prop-group')];
  const buttons = [...document.querySelectorAll('#prop-law-filters .pill, #prop-tier-filters .pill')];
  function paint() {
    let n = 0;
    cards.forEach(c => {
      const on = (pick.law === 'all' || c.dataset.law === pick.law) && (pick.tier === 'all' || c.dataset.tier === pick.tier);
      c.hidden = !on;
      if (on) n++;
    });
    groups.forEach(g => { g.hidden = !g.querySelector('.prop:not([hidden])'); });
    buttons.forEach(b => b.setAttribute('aria-pressed', pick[b.dataset.axis] === b.dataset.value));
    $('#prop-empty').hidden = n > 0;
    $('#prop-count').textContent = n === cards.length ? `Se muestran las ${n} propuestas.`
      : (n === 1 ? 'Se muestra 1' : `Se muestran ${n}`) + ` de ${cards.length} propuestas.`;
  }
  buttons.forEach(b => b.addEventListener('click', () => { pick[b.dataset.axis] = b.dataset.value; paint(); }));
  paint();
})();

// ---- paper backgrounds and layout -----------------------------------------------------------
function drawCanvasPaper() {
  document.querySelectorAll('.canvas').forEach(c => {
    const svg = $('.paper', c), W = c.clientWidth, H = c.clientHeight;
    svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
    svg.replaceChildren();
    drawPaper(svg, W, H, +c.dataset.seed, 24);
  });
}
function drawAll() {
  drawHero();
  drawOrgans();
  drawChart();
  drawIsr();
  drawResico();
  drawAgui();
  drawLiq();
  drawSeats();
  drawWaffle();
  drawPen();
  drawSalto();
  drawJuris();
  drawLinter();
  drawBa();
  paintInspector();
  paintMetrics();
  drawCanvasPaper();
}
let lastW = window.innerWidth, timer = 0;
window.addEventListener('resize', () => {
  clearTimeout(timer);
  timer = setTimeout(() => {
    if (window.innerWidth === lastW && window.innerWidth > 900) { drawHero(); return; }
    lastW = window.innerWidth;
    drawAll();
  }, 120);
});
drawAll();

// Page index. The active entry is the last section whose top has crossed a line 30% down the window;
// an IntersectionObserver on that line and a scroll listener both feed the same check.
(function () {
  const toc = $('#toc'), bar = $('.toc-bar', toc), toggle = $('#toc-toggle'), now = $('#toc-now');
  const strip = $('#toc-strip'), panel = $('#toc-panel'), shade = $('#toc-shade');
  const links = [...panel.querySelectorAll('a[data-spy]')], chips = [...strip.querySelectorAll('a')];
  const ids = links.map(a => a.dataset.spy), targets = ids.map(id => document.getElementById(id));
  const wide = window.matchMedia('(min-width: 1180px)');
  let active = null, locked = false, idle = 0, frame = 0;

  function setOpen(open, refocus) {
    toc.classList.toggle('open', open);
    toggle.setAttribute('aria-expanded', String(open));
    shade.hidden = !open;
    if (refocus) toggle.focus({ preventScroll: true });
  }
  function paint(id) {
    if (id === active) return;
    active = id;
    const link = links[ids.indexOf(id)];
    links.forEach(a => { if (a === link) a.setAttribute('aria-current', 'location'); else a.removeAttribute('aria-current'); });
    now.textContent = link.dataset.now;
    toc.classList.toggle('in-dossier', id.startsWith('frontera'));
    let chip = null;
    chips.forEach(c => { const on = c.dataset.spy === id; c.classList.toggle('on', on); if (on) chip = c; });
    if (chip) strip.scrollLeft = chip.offsetLeft - (strip.clientWidth - chip.offsetWidth) / 2;
    if (wide.matches) {
      const r = link.getBoundingClientRect(), box = toc.getBoundingClientRect();
      if (r.top < box.top + 8 || r.bottom > box.bottom - 8) toc.scrollTop += r.top - box.top - box.height / 2;
    }
  }
  function spy() {
    const line = (wide.matches ? 0 : bar.offsetHeight) + Math.max(120, window.innerHeight * 0.3);
    let id = ids[0];
    for (let i = 1; i < ids.length; i++) if (targets[i].getBoundingClientRect().top <= line) id = ids[i];
    paint(id);
  }
  function request() {
    if (frame) return;
    frame = requestAnimationFrame(() => { frame = 0; if (!locked) spy(); });
  }
  // a jump holds its target as the active entry until the smooth scroll settles
  function release() { locked = false; spy(); }
  function hold(ms) { clearTimeout(idle); idle = setTimeout(release, ms); }

  toggle.addEventListener('click', () => setOpen(!toc.classList.contains('open'), false));
  shade.addEventListener('click', () => setOpen(false, false));
  document.addEventListener('keydown', e => {
    if (e.key === 'Escape' && toc.classList.contains('open')) { e.preventDefault(); setOpen(false, true); }
  });
  document.addEventListener('click', e => {
    const a = e.target.closest('a[href^="#"]');
    if (!a) return;
    const id = a.getAttribute('href').slice(1);
    if (!ids.includes(id)) return;
    if (toc.contains(a)) setOpen(false, false);
    locked = true;
    paint(id);
    hold(400);
  });
  window.addEventListener('scroll', () => { if (locked) hold(160); else request(); }, { passive: true });
  window.addEventListener('resize', request);
  wide.addEventListener('change', () => { setOpen(false, false); request(); });
  if ('IntersectionObserver' in window) {
    const io = new IntersectionObserver(request, { rootMargin: '-30% 0px -70% 0px' });
    targets.forEach(t => io.observe(t));
  }
  spy();
})();
"""

year_pills = "".join(
    f'<button class="pill" type="button" data-year="{y}" aria-pressed="{str(y == reform_years[0]).lower()}">'
    f"{y} · {ordinary[y]} h</button>"
    for y in reform_years
)
spread_steps = "".join(
    f'<button type="button" data-year="{y}" aria-label="{y}: más {spread_pct(y)} por ciento"><i></i>{y}<br>+{spread_pct(y)}%</button>'
    for y in reform_years
)
def preset_pills(presets, default):
    return "".join(
        f'<button class="pill" type="button" data-preset="{key}" aria-pressed="{str(key == default).lower()}">'
        f'{esc(v["pill"])}</button>'
        for key, v in presets.items()
    )


isr_pills = preset_pills(isr_presets, ISR_DEFAULT)
nom_pills = preset_pills(nom_presets, NOM_DEFAULT)
resico_tabs = "".join(
    f'<button type="button" data-tab="{period}" aria-pressed="{str(period == RESICO_DEFAULT).lower()}">{esc(RESICO_COPY[period]["tab"])}</button>'
    for period in resico_views
)
resico_steps = "".join(
    f'<div class="readout" data-resico="{period}"{"" if period == RESICO_DEFAULT else " hidden"}>'
    + "".join(
        f'<div><p class="k">{"<i class=\"dab rose\"></i>" if c is cliffs[-1] else ""}Al rebasar {money(c["g"])}</p>'
        f'<p class="v">−{money(c["drop"])}</p><p class="u">la tasa pasa de {c["from"]} a {c["to"]}</p></div>'
        for c in cliffs
    )
    + "</div>"
    for period, cliffs in resico_cliffs.items()
)
def tab_buttons(views, default):
    return "".join(
        f'<button type="button" data-tab="{key}" aria-pressed="{str(key == default).lower()}">{esc(v["tab"])}</button>'
        for key, v in views.items()
    )


agui_tabs = tab_buttons(agui_views, AGUI_DEFAULT)
liq_tabs = tab_buttons(liq_views, LIQ_DEFAULT)
zl_table_html = (
    '<div class="ledger"><table><thead><tr><th scope="col">Ley abrogada</th><th scope="col" class="opt">Abrogación (DOF)</th>'
    '<th scope="col" class="opt">Hoy rige</th><th scope="col" class="num">Artículos</th><th scope="col" class="num">Leyes</th></tr></thead><tbody>'
    + "".join(
        f'<tr><th scope="row">{esc(r["name"])}</th><td class="opt">{esc(r["date"])}</td><td class="opt">{esc(r["replacement"])}</td>'
        f'<td class="num"><b>{r["articles"]}</b></td><td class="num">{r["laws"]}</td></tr>'
        for r in zl_rows
    )
    + "</tbody></table></div>"
)
EPI_ROWS = [
    (
        "Remisiones",
        f"Las {summary['references']:,} remisiones se resuelven contra el texto capturado: cada una apunta a un artículo que existe y no está "
        f"derogado, o queda en la lista de fallas. {summary['fraction_references_checked']:,} se comprueban hasta la fracción citada.",
        f"Si una falla es un defecto real. Las {confirmed_total} confirmadas se cotejaron una por una contra el texto oficial; las demás "
        "resultaron citas desde artículos sin vigencia, errores de extracción o leyes que faltan en el corpus.",
    ),
    (
        "Cálculos y lecturas",
        f"Que las consecuencias de los {len(FORMAL_MODULES)} análisis formales —saltos de tarifa, topes, lecturas que se contradicen— se siguen "
        "de las reglas tal como quedaron transcritas.",
        "Que la transcripción sea fiel al texto oficial, y cuál de dos lecturas debe prevalecer. Lo segundo lo resuelve un tribunal.",
    ),
    (
        "Axiomas",
        f"<i>Audit.lean</i> imprime con <i>#print axioms</i> los axiomas de {AUDIT_THEOREMS} teoremas de los {len(HAND_MODULES)} módulos formales, "
        f"y <i>tools/audit.sh</i> falla si aparece alguno fuera de los tres estándar de Lean ({spanish_list(STANDARD_AXIOMS)}), "
        "un «sorry» o un atajo de cómputo.",
        "Que el enunciado de cada teorema capture la pregunta jurídica que importa. Eso se revisa leyendo el enunciado, no la prueba.",
    ),
    (
        "Pruebas negativas",
        f"<i>MxLaw.Mutation</i> altera a propósito un fragmento limpio de {len(MUTATION_TESTS)} maneras —borra o deroga un artículo citado, "
        "deroga o quita una fracción, cruza apartados, duplica una clave, corrompe el índice y omite el ajuste de una iniciativa— y demuestra "
        "que el verificador detecta cada una.",
        "Vigencia, validez constitucional e interpretación (Nivel 4). Ninguna prueba formal sustituye a un juez, y nada de esto es asesoría legal.",
    ),
]
assert len(EPI_ROWS) == 4
epi_html = "".join(
    f'<div class="epi-row" role="row"><h3 role="rowheader">{esc(topic)}</h3>'
    f'<p class="yes" role="cell"><span class="epi-l">Lo certifica el núcleo de Lean</span>{yes}</p>'
    f'<p class="no" role="cell"><span class="epi-l">Queda fuera: criterio humano o judicial</span>{no}</p></div>'
    for topic, yes, no in EPI_ROWS
)
organ_cards_html = "".join(
    f'<article class="card mini"><p class="card-top"><span class="tag">{esc(c["tag"])}</span></p>'
    f'<h3>{esc(c["where"])}</h3><blockquote lang="es">«…{esc(c["quote"])}…»</blockquote></article>'
    for c in organ_cards
)
juris_tabs = tab_buttons(juris_views, JURIS_DEFAULT)
juris_pills = "".join(
    f'<button class="pill" type="button" data-pick="{key}" aria-pressed="{str(key == JL_DEFAULT_PICK).lower()}">{esc(v["pill"])}</button>'
    for key, v in jl_picks.items()
)
level0_cards_html = "".join(
    f'<article class="card"><p class="card-top"><span class="tag">{esc(c["tag"])}</span>'
    f'<span class="where-pill">{esc(c["place"])}</span></p>'
    f'<h4>{esc(c["headline"])}</h4><p class="card-body">{esc(c["body"])}</p>'
    f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div>'
    f'<div><dt>Lección</dt><dd>{esc(c["lesson"])}</dd></div></dl></article>'
    for c in level0_cards
)
assert len(level0_cards) == len(l0_cases) == 4
linter_tabs = tab_buttons(linter_views, LINTER_DEFAULT)
linter_cards_html = "".join(
    f'<article class="card"><p class="card-top"><span class="tag">{esc(c["tag"])}</span>'
    f'<span class="where-pill">{esc(c["pill"])}</span><span class="count">{esc(c["scope"])}</span></p>'
    f'<h4>{esc(c["headline"])}</h4><p class="card-body">{esc(c["body"])}</p>'
    '<ol class="replay">'
    + "".join(f'<li class="{tint}"><i class="dab {tint}"></i><b>{esc(k)}</b><span>{esc(text)}</span></li>' for tint, k, text in c["steps"])
    + f'</ol><blockquote lang="es">«{esc(c["quote"])}»</blockquote>'
    f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div></dl></article>'
    for c in linter_cards
)
assert len(linter_cards) == len(BL_REPLAYS) == 2


def dots(n, tint=""):
    return "<i></i>" * n if not tint else f'<i class="{tint}"></i>' * n


scjn_pct = 100 * SCJN_YEARS[94] // SCJN_YEARS[97]
assert scjn_pct == 50 and SCJN_YEARS[97] == 4
cpeum_proofs = [
    {
        "tint": "blue", "where": "Arts. 94 y 97", "kind": "Contradicción directa",
        "headline": f"La presidencia de la Corte dura {SCJN_YEARS[94]} años en un artículo y {SCJN_YEARS[97]} en otro",
        "aria": f"El artículo 94 fija una presidencia rotatoria de {SCJN_YEARS[94]} años; el artículo 97, una de {SCJN_YEARS[97]} años elegida por el Pleno.",
        "fig": (
            f'<div class="pf-row"><p class="pf-l"><b>Art. 94</b> · rotatoria, según los votos de cada candidatura</p>'
            f'<div class="pf-track"><i class="blue" style="width:{scjn_pct}%"></i><span>{SCJN_YEARS[94]} años</span></div></div>'
            f'<div class="pf-row"><p class="pf-l"><b>Art. 97</b> · elegida por el Pleno de entre sus miembros</p>'
            f'<div class="pf-track"><i class="rose" style="width:100%"></i><span>{SCJN_YEARS[97]} años</span></div></div>'
            '<p class="pf-axis">' + "".join(f"<span>{y}</span>" for y in range(SCJN_YEARS[97])) + f"<span>{SCJN_YEARS[97]} años</span></p>"
        ),
        "verdict": f"{SCJN_YEARS[94]} ≠ {SCJN_YEARS[97]}. Ninguna regla cumple los dos artículos a la vez.",
        "body": f"La reforma judicial del {CPEUM_REFORM_DATE} cambió el artículo 94 y dejó intacto el 97. Los dos textos difieren en la duración del cargo y en quién lo asigna.",
    },
    {
        "tint": "rose", "where": "Art. 100", "kind": "Principio del palomar",
        "headline": f"Con {tdj_pleno} magistrados, {tdj_quorum} votos obligan a que {tdj_repeat} revisen su propio fallo",
        "aria": (
            f"De {tdj_pleno} integrantes, {tdj_commission} forman la comisión de primera instancia y {tdj_others} son ajenos. "
            f"La apelación exige {tdj_quorum} votos."
        ),
        "fig": (
            '<div class="pf-seats">'
            f'<div><p class="dots">{dots(tdj_commission, "rose")}</p><span class="brace"></span><p class="cap"><b>{tdj_commission}</b> en la comisión de primera instancia</p></div>'
            f'<div><p class="dots">{dots(tdj_others, "sage")}</p><span class="brace"></span><p class="cap"><b>{tdj_others}</b> ajenos a ella</p></div>'
            "</div>"
            f'<p class="pf-l">Apelación ante el Pleno, por mayoría de <b>{tdj_quorum} votos</b></p>'
            f'<p class="dots votes">{dots(tdj_others, "sage")}{dots(tdj_repeat, "rose")}<span>{tdj_others} ajenos + {tdj_repeat} de la comisión</span></p>'
        ),
        "verdict": f"Para llegar a {tdj_quorum} votos, al menos {tdj_repeat} jueces apelados deben volver a votar.",
        "body": f"El Tribunal de Disciplina Judicial resuelve en comisiones de {tdj_commission} y sus fallos se impugnan ante el Pleno de {tdj_pleno}. Solo {tdj_others} magistrados no participaron en la primera instancia.",
    },
    {
        "tint": "ochre", "where": "Art. 127, fr. III", "kind": "Excepción vacía",
        "headline": f"La excepción salarial queda vacía si el superior gana {A127_CAP_PCT}% o más que el Presidente",
        "aria": f"Si el superior gana menos de {A127_CAP_PCT}% del sueldo presidencial, la excepción cabe. De {A127_CAP_PCT}% a 100%, es imposible.",
        "fig": (
            '<p class="pf-l">Sueldo del superior jerárquico, como parte del sueldo presidencial</p>'
            f'<div class="pf-split"><span class="ok" style="width:{A127_CAP_PCT}%">la excepción cabe</span>'
            f'<span class="void" style="width:{100 - A127_CAP_PCT}%">∅ excepción imposible</span></div>'
            f'<p class="pf-axis tri"><span>0%</span><span><b>{A127_CAP_PCT}%</b><br>tope de la excepción</span><span><b>100%</b><br>Presidente</span></p>'
        ),
        "verdict": f"Con un superior en la mitad derecha de la escala, nadie puede ganar más que él sin rebasar el tope de {A127_CAP_PCT}%.",
        "body": "La fracción III permite ganar más que el superior por trabajo técnico especializado o por tener varios empleos públicos, pero limita la suma a la mitad del sueldo presidencial.",
    },
    {
        "tint": "sage", "where": "Arts. 74, fr. IV, y 83", "kind": f"Plazo de {BUDGET_TRANSITION} días",
        "headline": f"En año de relevo presidencial, Diputados tiene {BUDGET_TRANSITION} días para aprobar el Presupuesto",
        "aria": f"En un año ordinario hay {BUDGET_REGULAR} días entre el 8 de septiembre y el 15 de noviembre. En año de relevo, la entrega y la aprobación vencen el 15 de noviembre.",
        "fig": (
            '<div class="pf-row"><p class="pf-l"><b>Año ordinario</b> · el Ejecutivo entrega a más tardar el 8 de septiembre</p>'
            f'<div class="pf-track"><i class="sage" style="width:100%"></i><span>{BUDGET_REGULAR} días</span></div></div>'
            '<div class="pf-row"><p class="pf-l"><b>Año de relevo</b> · puede entregar hasta el 15 de noviembre</p>'
            f'<div class="pf-track"><i class="rose end"></i><span class="end">{BUDGET_TRANSITION} días</span></div></div>'
            '<p class="pf-axis"><span>8 sep</span><span>15 nov, límite para aprobar</span></p>'
        ),
        "verdict": "En año de relevo, el plazo para entregar y el plazo para aprobar vencen el mismo día.",
        "body": "La Cámara de Diputados debe aprobar el Presupuesto a más tardar el 15 de noviembre. Cuando inicia un sexenio, el Ejecutivo puede entregar el proyecto ese mismo día.",
    },
]
assert len(cpeum_proofs) == CPEUM_LOGIC
cpeum_proofs_html = "".join(
    f'<article class="proof {c["tint"]}"><p class="proof-k"><span>{esc(c["where"])}</span><em>{esc(c["kind"])}</em></p>'
    f'<h4>{esc(c["headline"])}</h4>'
    f'<div class="proof-fig" role="img" aria-label="{esc(c["aria"])}">{c["fig"]}<p class="pf-verdict">{esc(c["verdict"])}</p></div>'
    f'<p class="proof-d">{esc(c["body"])}</p></article>'
    for c in cpeum_proofs
)
cpeum_filters = [("all", "Todos", CPEUM_FINDINGS)] + [
    (CPEUM_GROUPS[g][0], CPEUM_GROUPS[g][2], cpeum_group_counts[g]) for g in CPEUM_GROUPS
]
assert [(label, n) for _, label, n in cpeum_filters] == [
    ("Todos", 14), ("Contradicciones lógicas", 4), ("Citas y numeración", 6), ("Instituciones extintas", 4)]
assert all(n == sum(key == "all" or c["group"] == key for c in cpeum_cards) for key, _, n in cpeum_filters)
cpeum_pills = "".join(
    f'<button class="pill" type="button" data-filter="{key}" aria-pressed="{str(key == CPEUM_DEFAULT).lower()}">{label} ({n})</button>'
    for key, label, n in cpeum_filters
)
cpeum_cards_html = "".join(
    f'<article class="card" data-group="{c["group"]}"{"" if CPEUM_DEFAULT in ("all", c["group"]) else " hidden"}>'
    f'<p class="card-top"><span class="tag">{esc(c["tag"])}</span><span class="where-pill">{esc(c["pill"])}</span>'
    + ('<span class="count proved"><i class="dab sage"></i>Demostrado en Lean</span>' if c["proved"] else "")
    + f'</p><h4>{esc(c["headline"])}</h4><p class="card-body">{esc(c["body"])}</p>'
    + "".join(f'<blockquote lang="es">«{esc(q)}»<cite>{esc(where)}</cite></blockquote>' for where, q in c["quotes"])
    + f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div>'
    f'<div><dt>Verificación</dt><dd>Segunda lectura contra el texto vigente{", con prueba en Lean" if c["proved"] else ""}</dd></div></dl></article>'
    for c in cpeum_cards
)
cpeum_html = (
    '<div class="head">'
    f'<p class="bloque-tag"><b>E</b>Constitución completa · {CPEUM_ARTICLES} artículos</p>'
    f"<h3>Leímos los {CPEUM_ARTICLES} artículos de la Constitución: {CPEUM_LOGIC} contradicciones matemáticas y {CPEUM_TEXTUAL} fallos de texto</h3>"
    f'<p class="stand">Recorrimos el texto vigente completo, {CPEUM_CHARS:,} caracteres, y lo convertimos en {CPEUM_RULES} reglas tipadas, '
    f"cada una con su cita textual. De {CPEUM_CANDIDATES} inconsistencias candidatas, {CPEUM_FINDINGS} resistieron una segunda lectura contra el texto. "
    f"Hay {cpeum_group_counts['logical_or_mathematical']} contradicciones lógicas o aritméticas que Lean demuestra, "
    f"{cpeum_group_counts['broken_or_misnumbered']} citas rotas o numeraciones duplicadas y "
    f"{cpeum_group_counts['residual_abolished']} instituciones extintas que el texto todavía nombra.</p>"
    "</div>"
    '<div class="strip trio">'
    f'<div><p class="n">{cpeum_audit["constitution_articles_covered"]} / {CPEUM_ARTICLES}</p><p class="l">artículos leídos completos, con {CPEUM_RULES} reglas tipadas y cotejadas con su cita textual</p></div>'
    f'<div><p class="n">{CPEUM_FINDINGS}</p><p class="l">hallazgos objetivos, verificados en segunda lectura contra el texto vigente</p></div>'
    f'<div><p class="n">{CPEUM_SIC}</p><p class="l">erratas oficiales marcadas «(sic)», en {CPEUM_SIC_ARTICLES} artículos constitucionales</p></div>'
    "</div>"
    f'<div class="head sub"><h4>Las {CPEUM_LOGIC} contradicciones que Lean demuestra</h4>'
    "<p>Cada figura resume una prueba que el núcleo de Lean verificó. Las citas textuales están en las tarjetas de abajo.</p></div>"
    f'<div class="proofs">{cpeum_proofs_html}</div>'
    f'<div class="head sub"><h4>Los {CPEUM_FINDINGS} hallazgos, con su cita textual</h4>'
    f'<div class="pills" id="cpeum-filters" role="group" aria-label="Filtrar hallazgos de la Constitución">{cpeum_pills}</div></div>'
    f'<div class="cards cpeum-cards" id="cpeum-cards">{cpeum_cards_html}</div>'
    '<div class="head sub"><h4>Quórums y mayorías, con la aritmética comprobada</h4>'
    "<p>Lean calcula los umbrales que la Constitución expresa como fracciones o porcentajes.</p></div>"
    '<div class="readout fine quorum">'
    f'<div><p class="k">Quórum para sesionar, art. 63</p><p class="v">{quorum["dip"]} / {deputies}</p><p class="u">diputados. En el Senado, {quorum["sen"]} de {senators}</p></div>'
    f'<div><p class="k">Acción de inconstitucionalidad, art. 105</p><p class="v">33%</p><p class="u">de una cámara: {quorum["ai_dip"]} diputados o {quorum["ai_sen"]} senadores</p></div>'
    f'<div><p class="k">Invalidez de una norma, art. 105</p><p class="v">{quorum["scjn"]} / {ministros}</p><p class="u">votos en el Pleno de la Suprema Corte</p></div>'
    f'<div><p class="k">Reforma constitucional, art. 135</p><p class="v">{quorum["amend_min"]} a {quorum["amend_max"]}</p>'
    f'<p class="u">votos de diputados, dos tercios de los presentes: desde el quórum mínimo hasta el pleno completo. Además, {quorum["states"]} de {legislatures} congresos locales</p></div>'
    "</div>"
    f'<p class="aside">Auditoría estrictamente textual y matemática de los {CPEUM_ARTICLES} artículos vigentes: no adopta postura política ni sustituye la interpretación constitucional de la Suprema Corte.</p>'
)
# Hallazgo 9: the whole section is built here, with its switches and static figures
pen_tabs = tab_buttons(pen_views, PEN_DEFAULT)
pen_year_buttons = "".join(
    f'<button type="button" data-ceav="{y}" aria-pressed="{str(str(y) == PEN_DEFAULT_YEAR).lower()}">{y}</button>' for y in PEN_YEARS
)
pen_zone_buttons = "".join(
    f'<button type="button" data-zone="{key}" aria-pressed="{str(key == PEN_DEFAULT_ZONE).lower()}">{esc(z["switch"])}</button>'
    for key, z in pen_zone.items()
)
pen_pills = "".join(
    f'<button class="pill" type="button" data-pick="{key}" aria-pressed="{str(key == LISR_DEFAULT_PICK).lower()}">{esc(p["pill"])}</button>'
    for key, p in lisr_picks.items()
)
assert len(PEN_THEOREMS) == 6 and len(PEN_BAND_NAMES) == 8
pen_last, pen_first = PEN_YEARS[-1], PEN_YEARS[0]
pen_section_html = (
    '<div class="head">'
    '<p class="kicker">Hallazgo 9: Seguridad social y deducciones</p>'
    "<h2>Bandas de cuotas que nadie puede ocupar y un escalón de un centavo en las pensiones del IMSS</h2>"
    '<p class="stand">El artículo 168 de la Ley del Seguro Social reparte la cuota patronal de cesantía en edad avanzada y vejez en ocho bandas, '
    f"con tasas que suben cada año de 2023 a {pen_last}. La primera banda se define con el salario mínimo; las otras siete, en UMA. "
    f"Con las cifras de {pen_first}, {len(pz_g['dead'])} bandas quedan por debajo del salario mínimo general y {len(pz_z['dead'])} por debajo del de la frontera norte. "
    "Una segunda vista revisa el tope de las deducciones personales del artículo 151 de la Ley del ISR, que también se mide en UMA.</p>"
    "</div>"
    '<div class="canvas" data-seed="59">'
    '<svg class="paper" aria-hidden="true"></svg>'
    '<div class="year-row"><div>'
    '<p class="fig-title" id="pen-title"></p>'
    '<p class="legend" data-pen="ceav">'
    '<span><i class="dab sage"></i>Cuota patronal por 30 días</span>'
    '<span><i class="dab hatch"></i>Banda inalcanzable</span>'
    '<span><i class="dash"></i>Tarifa sin salarios posibles</span></p>'
    '<p class="legend" data-pen="lisr" hidden>'
    '<span><i class="dab sage"></i>Deducción máxima vigente</span>'
    '<span><i class="dab ochre"></i>Lo que el tope en UMA deja fuera</span>'
    '<span><i class="dash"></i>15% sin tope y cinco salarios mínimos anuales</span></p>'
    "</div>"
    f'<div class="seg wrap" id="pen-tabs" role="group" aria-label="Elegir vista">{pen_tabs}</div>'
    "</div>"
    '<div class="seg-row preset-row" data-pen="ceav">'
    f'<div class="seg" id="pen-year" role="group" aria-label="Elegir año">{pen_year_buttons}</div>'
    f'<div class="seg" id="pen-zone" role="group" aria-label="Elegir zona salarial">{pen_zone_buttons}</div>'
    "</div>"
    f'<div class="pills preset-row" id="pen-pills" data-pen="lisr" role="group" aria-label="Elegir ingreso anual" hidden>{pen_pills}</div>'
    '<figure id="pen-chart" class="plot" data-pen="ceav"><svg role="img"></svg></figure>'
    '<figure id="pen-curve" class="plot" data-pen="lisr" hidden><svg role="img"></svg></figure>'
    '<ol class="bands" id="pen-bands" data-pen="ceav" aria-label="Las ocho bandas del artículo 168 y su tasa patronal"></ol>'
    '<p class="fig-note" id="pen-note"></p>'
    "</div>"
    '<p class="callout" id="pen-callout" aria-live="polite"></p>'
    '<div class="readout fine" data-pen="ceav">'
    '<div><p class="k"><i class="dab sage"></i>Con el salario mínimo exacto</p><p class="v" id="pen-min"></p><p class="u" id="pen-min-u"></p></div>'
    '<div><p class="k"><i class="dab sage"></i>Con un centavo más al día</p><p class="v" id="pen-plus"></p><p class="u" id="pen-plus-u"></p></div>'
    '<div><p class="k"><i class="dab rose"></i>Escalón del salario mínimo</p><p class="v" id="pen-jump"></p><p class="u" id="pen-jump-u"></p></div>'
    '<div><p class="k"><i class="dab ochre"></i>Escalón de 4 UMA</p><p class="v" id="pen-uma4"></p><p class="u" id="pen-uma4-u"></p></div>'
    "</div>"
    '<div class="readout fine" data-pen="lisr" hidden>'
    '<div><p class="k">Ingreso anual</p><p class="v" id="pen-income"></p><p class="u">ingreso total del ejercicio</p></div>'
    '<div><p class="k"><i class="dash"></i>15% del ingreso</p><p class="v" id="pen-pct"></p><p class="u">primer límite del artículo 151</p></div>'
    '<div><p class="k"><i class="dab sage"></i>Deducción máxima vigente</p><p class="v" id="pen-cap"></p><p class="u" id="pen-cap-u"></p></div>'
    '<div><p class="k"><i class="dab ochre"></i>Con cinco salarios mínimos anuales</p><p class="v" id="pen-smg"></p><p class="u" id="pen-smg-u"></p></div>'
    "</div>"
    '<div class="metrics joined">'
    '<div class="metric">'
    '<p class="k"><i class="dab rose"></i>Bandas inalcanzables</p>'
    f'<p class="v wrap">{len(pz_g["dead"])}<small>y</small>{len(pz_z["dead"])}</p>'
    f'<p class="u">de las {len(PEN_BAND_NAMES)} bandas del artículo 168, en la zona general y en la frontera norte</p>'
    f'<p class="d">En la zona general quedan fuera las bandas {pz_g["dead"][0] + 1} a {pz_g["dead"][-1] + 1}; en la frontera norte, las bandas {pz_z["dead"][0] + 1} a {pz_z["dead"][-1] + 1}. '
    f"La banda 2 es un intervalo vacío en ambas zonas: empieza en 1.01 salarios mínimos y termina, más abajo, en {uma_label(PEN_MULTIPLES[0])}.</p>"
    "</div>"
    '<div class="metric">'
    f'<p class="k"><i class="dab ochre"></i>Un centavo más de salario, en {pen_last}</p>'
    f'<p class="v wrap"><span class="nb">+{money(pz_g["jump"][pen_last])}</span><small>y</small><span class="nb">+{money(pz_z["jump"][pen_last])}</span></p>'
    '<p class="u">al mes de cuota patronal, en la zona general y en la frontera norte</p>'
    f'<p class="d">En {pen_first} el mismo centavo cuesta +{money(pz_g["jump"][pen_first])} y +{money(pz_z["jump"][pen_first])}. La tasa de la banda 1 queda fija en {rate_pct(PEN_RATES[pen_first][0])} '
    f"y las demás suben hasta {pen_last}: la cuota llega a ser {times_ratio(pz_g['cost1'][pen_last], pz_g['cost0'][pen_last])} y "
    f"{times_ratio(pz_z['cost1'][pen_last], pz_z['cost0'][pen_last])} veces la del salario mínimo.</p>"
    "</div>"
    '<div class="metric">'
    '<p class="k"><i class="dab blue"></i>Tope de deducciones, LISR art. 151</p>'
    f'<p class="v wrap"><span class="nb">−{money(lisr_erosion)}</span></p>'
    '<p class="u">al año entre cinco UMA y cinco salarios mínimos anuales</p>'
    f'<p class="d">Cinco UMA anuales son {money(lisr_cap)}; cinco salarios mínimos generales elevados al año, {money(lisr_smg_cap)}. '
    f"Desde {money(lisr_cross)} de ingreso anual, la deducción máxima es la misma para cualquier ingreso.</p>"
    "</div>"
    "</div>"
    '<p class="aside"><strong>Hasta dónde llega la prueba.</strong> Los seis teoremas de '
    f'<a href="{REPO_URL}/blob/main/MxLaw/PensionesLss2030.lean">MxLaw/PensionesLss2030.lean</a> son aritmética sobre las tasas, la UMA y los salarios mínimos '
    f"publicados para {pen_first}. No determinan la cuota de ninguna empresa ni la deducción de ninguna persona.</p>"
)

# Hallazgo 10
def smc_pct(share):
    return f"{share:.2f}".rstrip("0").rstrip(".")


def smc_row(label, value, was=None, now=None, open_cap=False):
    bar = ""
    if now is not None:
        bar = (
            '<span class="sm-bar" aria-hidden="true">'
            f'<i class="to{" open" if open_cap else ""}" style="width:{smc_pct(now)}%"></i><i style="width:{smc_pct(was)}%"></i></span>'
        )
    return f'<div class="sm-row"><span>{label}</span><b>{value}</b>{bar}</div>'


def smc_card(tint, number, kind, where, headline, key, rows, note, body):
    return (
        f'<article class="proof {tint}"><p class="proof-k">{number} · {kind}<em>{where}</em></p><h4>{headline}</h4>'
        f'<div class="proof-fig"><p class="sm-key"><span><i></i>{key[0]}</span><span><i class="to"></i>{key[1]}</span></p>'
        + "".join(rows)
        + (f'<p class="pf-note">{note}</p>' if note else "")
        + f'</div><p class="proof-d">{body}</p></article>'
    )


smc_g, smc_z = smc_month["general"], smc_month["zlfn"]
smc_ceav_scale = pz_z["cost1"][2030]
smc_cap_scale = 25
smc_ot_share = {k: v["taxable"] / v["pay1"] for k, v in smc_ot.items()}
smc_cards = [
    smc_card(
        "rose", 1, "Cuota obrera del IMSS", "LSS, art. 36",
        f"El trabajador recibe {money(imss_drop1)} menos al mes",
        ("Salario mínimo exacto", "Un centavo más"),
        [
            smc_row("Cuota obrera al mes", f"{money(worker_imss(smg_monthly))} → {money(worker_imss(smg_step))}", 0, 100),
            smc_row("Sueldo neto al mes", f"{money(real_net(smg_monthly))} → {money(real_net(smg_step))}"),
            smc_row("Sueldo bruto que recupera ese neto", money(imss_be1)),
        ],
        "",
        "Con el salario mínimo exacto, el patrón paga íntegra la cuota del trabajador. Con un centavo más, la cuota pasa al trabajador, "
        f"y el neto no se recupera hasta ganar {money(imss_be1)} brutos: una zona muerta de {money(imss_dead1)}.",
    ),
    smc_card(
        "ochre", 2, "Cuota patronal de retiro", "LSS, art. 168",
        f"El patrón paga hasta {money(pz_z['jump'][2030])} más al mes en 2030",
        ("Salario mínimo exacto", "Un centavo más al día"),
        [
            smc_row(f"{name}, 2030", f"{money(z['cost0'][2030])} → {money(z['cost1'][2030])}",
                    100 * z["cost0"][2030] / smc_ceav_scale, 100 * z["cost1"][2030] / smc_ceav_scale)
            for name, z in (("Zona general", pz_g), ("Frontera norte", pz_z))
        ],
        "",
        f"El centavo saca al trabajador de la primera banda, la única que se mide en salarios mínimos, y lo deja en la banda {pz_g['land'] + 1} en la zona general "
        f"y en la {pz_z['land'] + 1} en la frontera norte, porque las {len(pz_g['dead'])} y {len(pz_z['dead'])} bandas intermedias son inalcanzables. "
        f"La cuota sube {money(pz_g['jump'][2030])} y {money(pz_z['jump'][2030])} al mes en 2030; en 2026, {money(pz_g['jump'][2026])} y {money(pz_z['jump'][2026])}.",
    ),
    smc_card(
        "blue", 3, "ISR de las horas extra", "LISR, art. 93, fr. I",
        "Las horas extra pasan de exentas a gravadas por mitad",
        ("Parte gravada con el mínimo exacto: nada", "Parte gravada con un centavo más al día"),
        [
            smc_row(label, f"$0 → {money(smc_ot[k]['taxable'])}", 0, 100 * smc_ot_share[k])
            for label, k in (
                ("Zona general, 9 horas a la semana", ("general", 9)),
                ("Zona general, 12 horas", ("general", 12)),
                ("Frontera norte, 12 horas", ("zlfn", 12)),
            )
        ],
        "Pesos gravados por semana; la barra completa es el pago semanal de horas extra.",
        "Quien gana el salario mínimo no paga ISR por sus horas extra dentro del límite legal. Para los demás, la exención es de 50% y no puede pasar de "
        f"cinco UMA a la semana ({money(smc_ot_cap)}). Con las 12 horas que la reforma laboral permitirá en 2030, ese tope alcanza al salario de la frontera norte: "
        f"de {money(smc_ot['zlfn', 12]['pay1'])} quedan gravados {money(smc_ot['zlfn', 12]['taxable'])}, más de 55%.",
    ),
    smc_card(
        "sage", 4, "Descuentos en nómina", "LFT, arts. 97 y 110",
        "Los topes a los descuentos del salario se abren",
        ("Tope con el salario mínimo", "Tope con cualquier otro salario"),
        [
            smc_row("Créditos FONACOT", "10% → 20%", 100 * 10 / smc_cap_scale, 100 * 20 / smc_cap_scale),
            smc_row("Renta de la habitación", "10% → 15%", 100 * 10 / smc_cap_scale, 100 * 15 / smc_cap_scale),
            smc_row("Crédito del INFONAVIT", "20% → sin tope", 100 * 20 / smc_cap_scale, 100, True),
        ],
        f"La barra completa equivale a {smc_cap_scale}% del salario.",
        "El artículo 97 protege el salario mínimo y el 110 rige para todos los demás. El descuento máximo por créditos FONACOT pasa de "
        f"{money(smc_fonacot(True, smc_g))} a {money(smc_fonacot(False, smc_g + 1))} al mes en la zona general, y el de un crédito del INFONAVIT "
        "deja de tener un porcentaje máximo en la ley: basta la aceptación libre del trabajador.",
    ),
]
assert [money(v) for v in (imss_drop1, imss_dead1, real_net(smg_monthly), real_net(smg_step), pz_g["jump"][2030], pz_z["jump"][2030])] == [
    "$235.52", "$271.87", "$9,317.55", "$9,082.03", "$570.46", "$961.36"]
assert [money(smc_ot[k]["taxable"]) for k in (("general", 9), ("general", 12), ("zlfn", 12))] == ["$354.43", "$472.58", "$736.09"]
assert (money(smc_ot_cap), money(smc_fonacot(True, smc_g)), money(smc_fonacot(False, smc_g + 1))) == ("$586.55", "$945.12", "$1,890.24")
assert (len(pz_g["dead"]), len(pz_z["dead"])) == (3, 5)
smg_share_html = (
    f'<div class="share" role="img" aria-label="{esc("; ".join(f"{r["name"]}: {r["n"]} artículos, {r["pct"]}%" for r in smg_rows))}.">'
    + "".join(f'<span class="{r["tint"]}" style="flex:{r["n"]} 1 0">{r["n"]}</span>' for r in smg_rows)
    + "</div>"
    '<p class="legend">'
    + "".join(f'<span><i class="dab {r["tint"]}"></i>{esc(r["name"])} · {r["pct"]}%</span>' for r in smg_rows)
    + "</p>"
)
smg_table_html = (
    '<div class="ledger"><table><thead><tr><th scope="col">Qué hace hoy la mención</th><th scope="col" class="opt">Qué contiene</th>'
    '<th scope="col" class="num opt">Federales</th><th scope="col" class="num opt">Estatales</th>'
    '<th scope="col" class="num">Artículos</th><th scope="col" class="num">Parte</th></tr></thead><tbody>'
    + "".join(
        f'<tr><th scope="row"><i class="dab {r["tint"]}"></i>{esc(r["name"])}</th><td class="opt">{esc(r["what"])}</td>'
        f'<td class="num opt">{r["federal"]}</td><td class="num opt">{r["state"]}</td>'
        f'<td class="num"><b>{r["n"]}</b></td><td class="num">{r["pct"]}%</td></tr>'
        for r in smg_rows
    )
    + "</tbody></table></div>"
)
smg_lawlist_html = '<ul class="lawlist">' + "".join(f'<li><span>{esc(r["name"])}</span><em>{esc(r["meta"])}</em></li>' for r in smg_fed_laws) + "</ul>"
smc_section_html = (
    '<div class="head">'
    '<p class="kicker">Hallazgo 10: Cascada del salario mínimo</p>'
    "<h2>Un centavo arriba del salario mínimo activa cuatro reglas a la vez</h2>"
    '<p class="stand">La Ley del Seguro Social, la del ISR y la Federal del Trabajo tratan distinto a quien gana exactamente el salario mínimo y a quien gana un centavo más. '
    f"Con las cifras de 2026, el salario mínimo es de {money(smc_g)} al mes en la zona general y de {money(smc_z)} en la frontera norte. "
    f"Lean calcula al centavo qué cambia al pasar a {money(smc_g + 1)} y a {money(smc_z + 1)}: la cuota obrera del IMSS, la cuota patronal de retiro, "
    "el ISR de las horas extra y los topes a los descuentos en nómina.</p>"
    "</div>"
    f'<div class="proofs shock">{"".join(smc_cards)}</div>'
    '<p class="fig-note">Cuotas y sueldos por 30 días con las cifras de 2026; las horas extra, por semana y pagadas al doble. '
    "Las tasas patronales de 2030 son las del calendario del artículo 168, aplicadas a los salarios y la UMA de 2026.</p>"
    '<div class="takeaways">'
    "<div>"
    "<h3>En la previsión social, el Congreso sí puso un piso</h3>"
    "<p>Para los vales de despensa y otras prestaciones de previsión social, el penúltimo párrafo del artículo 93 de la Ley del ISR incluye una cláusula que impide el salto: "
    "Lean demuestra, para cualquier salario, que ganar más nunca reduce la suma de salario y prestación exenta. El límite, en cambio, se encogió: "
    f"siete UMA anuales son {money(smc_cap7['uma'])}, {money(smc_cap7['general'] - smc_cap7['uma'])} menos (más de 62%) que siete salarios mínimos generales al año, "
    f"y {money(smc_cap7['zlfn'] - smc_cap7['uma'])} menos que siete de la frontera norte.</p>"
    "</div>"
    "<div>"
    "<h3>La indemnización por muerte en el trabajo depende de la zona</h3>"
    "<p>Los artículos 486, 495 y 502 de la Ley Federal del Trabajo topan el salario base en el doble del salario mínimo de la zona. "
    f"La indemnización máxima por muerte, de 5,000 días, es de {money(smc_death['general'])} en la zona general y de {money(smc_death['zlfn'])} en la frontera norte: "
    f"{money(smc_death['zlfn'] - smc_death['general'])} de diferencia. La de incapacidad permanente total, de 1,095 días, difiere en "
    f"{money(smc_disability['zlfn'] - smc_disability['general'])}.</p>"
    "</div>"
    "</div>"
    '<div class="head sub">'
    f"<h4>{SMG_ARTICLES} artículos vigentes de {SMG_LAWS} leyes todavía nombran al salario mínimo</h4>"
    f"<p>Solo {smg_active['n']} ({smg_active['pct']}%) siguen de verdad al salario que fija la CONASAMI: {smg_active['federal']} federales, en {len(smg_fed_laws)} leyes, "
    f"y {smg_active['state']} estatales, en {smg_state_active_laws}. El resto son topes que hoy se disputan con la UMA, multas que la UMA ya sustituyó, umbrales procesales y menciones institucionales.</p>"
    "</div>"
    '<div class="canvas" data-seed="61">'
    '<svg class="paper" aria-hidden="true"></svg>'
    f'<p class="fig-title">Los {SMG_ARTICLES} artículos, según lo que hoy hace su mención al salario mínimo</p>'
    + smg_share_html
    + "</div>"
    + smg_table_html
    + f'<p class="fig-title sub">Las {len(smg_fed_laws)} leyes federales con artículos que sí siguen al salario mínimo ({smg_active["federal"]} artículos)</p>'
    + smg_lawlist_html
    + f'<p class="aside"><strong>Hasta dónde llega la prueba.</strong> Los {len(SMC_THEOREMS)} teoremas de '
    f'<a href="{REPO_URL}/blob/main/MxLaw/SalarioMinimoCascada.lean">MxLaw/SalarioMinimoCascada.lean</a>, {SMC_AUDITED} de ellos listados en <i>Audit.lean</i>, '
    "son aritmética sobre las reglas transcritas y las cifras publicadas para 2026: no determinan el sueldo, la cuota ni el impuesto de ninguna persona. "
    f"La clasificación de los {SMG_ARTICLES} artículos (<a href=\"{REPO_URL}/blob/main/reviews/salario_minimo_260_leyes.json\">reviews/salario_minimo_260_leyes.json</a>) "
    f"es una lectura automatizada de menciones textuales, {smg_confidence['high']} con confianza alta y {smg_confidence['medium']} con confianza media; "
    "no decide qué unidad debe aplicarse en ningún caso.</p>"
)

# Apartado especial, bloque F
amparo_filters = [("all", "Todos", AMPARO_FINDINGS)] + [
    (AMPARO_GROUPS[g][0], AMPARO_GROUPS[g][2], amparo_group_counts[g]) for g in AMPARO_GROUPS
]
assert [(label, n) for _, label, n in amparo_filters] == [
    ("Todos", 8), ("Lógicos y procesales", 2), ("Citas desfasadas", 3), ("Órganos derogados", 3)]
assert all(n == sum(key == "all" or c["group"] == key for c in amparo_cards) for key, _, n in amparo_filters)
amparo_pills = "".join(
    f'<button class="pill" type="button" data-filter="{key}" aria-pressed="{str(key == AMPARO_DEFAULT).lower()}">{label} ({n})</button>'
    for key, label, n in amparo_filters
)
amparo_cards_html = "".join(
    f'<article class="card" data-group="{c["group"]}"{"" if AMPARO_DEFAULT in ("all", c["group"]) else " hidden"}>'
    f'<p class="card-top"><span class="tag">{esc(c["tag"])}</span><span class="where-pill">{esc(c["pill"])}</span>'
    + ('<span class="count proved"><i class="dab sage"></i>Formalizado en Lean</span>' if c["formal"] else "")
    + f'</p><h4>{esc(c["headline"])}</h4><p class="card-body">{esc(c["body"])}</p>'
    + "".join(f'<blockquote lang="es">«{esc(q)}»<cite>{esc(where)}</cite></blockquote>' for where, q in c["quotes"])
    + f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div>'
    f'<div><dt>Verificación</dt><dd>Segunda lectura contra el texto vigente{", con enunciado en Lean" if c["formal"] else ""}</dd></div></dl></article>'
    for c in amparo_cards
)
assert len(AMPARO_THEOREMS) == 5
amparo_html = (
    '<div class="head">'
    f'<p class="bloque-tag"><b>F</b>Auditoría integral · Ley de Amparo ({AMPARO_ARTICLES} artículos)</p>'
    f"<h3>Auditoría integral de la Ley de Amparo: {AMPARO_ARTICLES} artículos leídos, {AMPARO_FINDINGS} hallazgos con cita textual</h3>"
    f'<p class="stand">Leímos completos los {AMPARO_ARTICLES} artículos de la Ley de Amparo, {AMPARO_CHARS:,} caracteres, y extrajimos {AMPARO_DEADLINES} plazos y umbrales. '
    f"De {AMPARO_CANDIDATES} inconsistencias candidatas, {AMPARO_FINDINGS} resistieron una segunda lectura contra el texto, cada una con su cita textual: "
    f"{amparo_group_counts['logical_or_procedural']} lógicas o procesales, {amparo_group_counts['broken_or_misnumbered']} citas desfasadas y "
    f"{amparo_group_counts['residual_abolished']} menciones a órganos o normas que ya no existen. Cinco teoremas en Lean, sin axiomas adicionales, "
    f"fijan el inventario y formalizan {len(AMPARO_FORMALIZED)} de los hallazgos.</p>"
    "</div>"
    '<div class="strip">'
    f'<div><p class="n">{AMPARO_ARTICLES}</p><p class="l">artículos revisados, la ley completa</p></div>'
    f'<div><p class="n">{AMPARO_DEADLINES}</p><p class="l">plazos y umbrales extraídos del texto</p></div>'
    f'<div><p class="n">{AMPARO_FINDINGS}</p><p class="l">hallazgos verificados en segunda lectura, con cita textual</p></div>'
    f'<div><p class="n">{len(AMPARO_THEOREMS)}</p><p class="l">teoremas en Lean, sin axiomas adicionales</p></div>'
    "</div>"
    f'<div class="head sub"><h4>Los {AMPARO_FINDINGS} hallazgos, con su cita textual</h4>'
    f'<div class="pills" id="amparo-filters" role="group" aria-label="Filtrar hallazgos de la Ley de Amparo">{amparo_pills}</div></div>'
    f'<div class="cards cpeum-cards" id="amparo-cards">{amparo_cards_html}</div>'
    f'<p class="aside">Auditoría estrictamente textual y procesal de los {AMPARO_ARTICLES} artículos vigentes: no anticipa cómo resuelven los tribunales de amparo '
    "una antinomia en un caso concreto. Los teoremas están en "
    f'<a href="{REPO_URL}/blob/main/MxLaw/AmparoAuditoria.lean">MxLaw/AmparoAuditoria.lean</a> y los hallazgos, con sus citas, en '
    f'<a href="{REPO_URL}/blob/main/reviews/amparo_audit.json">reviews/amparo_audit.json</a>.</p>'
)
# Apartado especial, bloque G: four of the formalized findings as figures, then the twelve cards
def pct(part, whole):
    return f"{100 * part / whole:.2f}%"


a476_span = a476_to
notif_span = notif_due[82]
cnpp_proofs = [
    {
        "tint": "blue", "where": "Art. 476", "kind": "Plazos disjuntos",
        "headline": "Ningún día cumple a la vez los dos párrafos del artículo 476",
        "aria": (
            f"El párrafo segundo fija la audiencia dentro de los {A476_ADMISSION} días posteriores a la admisión del recurso. El párrafo primero, "
            f"entre {A476_LO} y {A476_HI} días después de que venza la adhesión. Si la adhesión vence el día {A476_ADHESION}, "
            f"los intervalos son del día 0 al {A476_ADMISSION} y del {a476_from} al {a476_to}: no comparten ningún día."
        ),
        "fig": (
            f'<div class="pf-row"><p class="pf-l"><b>Párr. 2</b> · dentro de los {A476_ADMISSION} días posteriores a la admisión</p>'
            f'<div class="pf-track"><i class="blue" style="width:{pct(A476_ADMISSION, a476_span)}"></i>'
            f'<i class="void" style="left:{pct(A476_ADMISSION, a476_span)};width:{pct(a476_from - A476_ADMISSION, a476_span)}"></i>'
            f"<span>días 0 a {A476_ADMISSION}</span></div></div>"
            f'<div class="pf-row"><p class="pf-l"><b>Párr. 1</b> · de {A476_LO} a {A476_HI} días después de que venza la adhesión</p>'
            f'<div class="pf-track"><i class="void" style="left:{pct(A476_ADMISSION, a476_span)};width:{pct(a476_from - A476_ADMISSION, a476_span)}"></i>'
            f'<i class="rose" style="left:{pct(a476_from, a476_span)};width:{pct(a476_to - a476_from, a476_span)}"></i>'
            f'<span class="mid" style="left:{pct((A476_ADMISSION + a476_from) / 2, a476_span)}">∅</span>'
            f'<span style="left:calc({pct(a476_from, a476_span)} + 10px)">días {a476_from} a {a476_to}</span></div></div>'
            '<p class="pf-ticks">'
            + "".join(f'<span style="left:{pct(d, a476_span)}">{d}</span>' for d in (0, A476_ADHESION, A476_ADMISSION, a476_from, a476_to))
            + "</p>"
            f'<p class="pf-note">Días desde la admisión del recurso. Ejemplo: la adhesión vence el día {A476_ADHESION}.</p>'
        ),
        "verdict": "Si la adhesión vence después de la admisión, los dos intervalos no comparten ningún día.",
        "body": "Los dos primeros párrafos del artículo fijan la fecha de la misma audiencia de alegatos con puntos de partida distintos.",
    },
    {
        "tint": "ochre", "where": "Arts. 82 y 87", "kind": "Choque de cómputo",
        "headline": "La misma notificación electrónica surte efectos en dos días distintos",
        "aria": (
            f"Con una notificación en el día 0 y un plazo de {NOTIF_WINDOW} días, el artículo 82 lleva el vencimiento al día {notif_due[82]} "
            f"y el artículo 87 al día {notif_due[87]}."
        ),
        "fig": (
            f'<div class="pf-row"><p class="pf-l"><b>Art. 82</b> · surte efectos al día siguiente (+{NOTIF_OFFSET[82]})</p>'
            f'<div class="pf-track"><i class="lag" style="width:{pct(NOTIF_OFFSET[82], notif_span)}"></i>'
            f'<i class="rose" style="left:{pct(NOTIF_OFFSET[82], notif_span)};width:{pct(NOTIF_WINDOW, notif_span)}"></i>'
            f'<span class="mid" style="left:{pct(NOTIF_OFFSET[82] / 2, notif_span)}">+{NOTIF_OFFSET[82]}</span>'
            f'<span style="left:calc({pct(NOTIF_OFFSET[82], notif_span)} + 10px)">vence el día {notif_due[82]}</span></div></div>'
            f'<div class="pf-row"><p class="pf-l"><b>Art. 87</b> · surte efectos el mismo día (+{NOTIF_OFFSET[87]})</p>'
            f'<div class="pf-track"><i class="sage" style="width:{pct(NOTIF_WINDOW, notif_span)}"></i>'
            f"<span>vence el día {notif_due[87]}</span></div></div>"
            '<p class="pf-ticks">' + "".join(f'<span style="left:{pct(d, notif_span)}">{d}</span>' for d in range(notif_span + 1)) + "</p>"
            f'<p class="pf-note">Días desde la notificación, con el plazo de apelación de {NOTIF_WINDOW} días del artículo 471.</p>'
        ),
        "verdict": f"Cada plazo de {NOTIF_WINDOW} días vence un día después según el artículo 82; la diferencia se repite con cualquier plazo.",
        "body": "El artículo 82 incluye los medios tecnológicos entre las notificaciones que surten efectos al día siguiente; el 87 fija el mismo día para la electrónica.",
    },
    {
        "tint": "rose", "where": "Arts. 239 y 240", "kind": "Polaridad invertida",
        "headline": "Cumplir los requisitos para recuperar un vehículo es, a la letra, causa para asegurarlo",
        "aria": (
            "El artículo 239 exige cuatro condiciones para entregar el vehículo: " + spanish_list([short for _, short, _ in VEHICLE_CHECKS])
            + f". El artículo 240 ordena asegurarlo si se presenta «{A240_TRIGGER}»."
        ),
        "fig": (
            f'<p class="pf-l"><b>Art. 239</b> · {len(VEHICLE_CHECKS)} condiciones para entregar el vehículo</p>'
            '<p class="pf-chips">' + "".join(f"<span>{esc(short)}</span>" for _, short, _ in VEHICLE_CHECKS) + "</p>"
            '<span class="brace"></span>'
            '<div class="pf-fork">'
            f'<div class="ok"><b>Art. 239</b>si se cumplen las {len(VEHICLE_CHECKS)}<strong>→ entregar</strong></div>'
            f'<div class="void"><b>Art. 240</b>si se presenta «{A240_TRIGGER}»<strong>→ asegurar</strong></div>'
            "</div>"
        ),
        "verdict": f"Todo vehículo que cumple las {len(VEHICLE_CHECKS)} condiciones de entrega activa también la causa literal de aseguramiento.",
        "body": "El artículo 240 remite a «los supuestos anteriores», que son las condiciones del 239 para devolver el vehículo, no los impedimentos.",
    },
    {
        "tint": "sage", "where": "Arts. 187 y 192 → Art. 167", "kind": "Párrafo desfasado",
        "headline": "Dos artículos remiten a fracciones de un párrafo que no las tiene",
        "aria": (
            f"Los artículos 187 y 192 citan las fracciones I, II y III del párrafo {A167_CITED} del artículo 167. "
            f"El párrafo {A167_CITED} tiene {A167_FRACS[A167_CITED]} fracciones; las {A167_FRACS[A167_ACTUAL]} fracciones fiscales están en el párrafo {A167_ACTUAL}."
        ),
        "fig": (
            '<p class="pf-l"><b>Art. 167</b> · dónde cae la cita a «las fracciones I, II y III del párrafo séptimo»</p>'
            '<div class="pf-map">'
            f'<span></span><div class="pf-block ok"><b>Párrafo {A167_ACTUAL}</b>'
            + '<span class="fr">' + "".join(f"<em>{r}</em>" for r in ("I", "II", "III")[: A167_FRACS[A167_ACTUAL]]) + "</span>"
            + f"<small>{A167_FRACS[A167_ACTUAL]} fracciones fiscales</small></div>"
            f'<span class="pf-from">Arts. 187 y 192<i>→</i></span><div class="pf-block void"><b>Párrafo {A167_CITED}</b>'
            f"<small>{A167_FRACS[A167_CITED]} fracciones · sustitución de la prisión preventiva oficiosa</small></div>"
            "</div>"
        ),
        "verdict": f"{A167_CITED} ≠ {A167_ACTUAL}. El párrafo citado no tiene fracciones; las tres están en el anterior.",
        "body": "Los artículos sobre acuerdos reparatorios y suspensión condicional excluyen supuestos fiscales con una remisión que cae un párrafo más abajo.",
    },
]
assert len(cnpp_proofs) == 4 and [c["tint"] for c in cnpp_proofs] == ["blue", "ochre", "rose", "sage"]
cnpp_proofs_html = "".join(
    f'<article class="proof {c["tint"]}"><p class="proof-k"><span>{esc(c["where"])}</span><em>{esc(c["kind"])}</em></p>'
    f'<h4>{esc(c["headline"])}</h4>'
    f'<div class="proof-fig" role="img" aria-label="{esc(c["aria"])}">{c["fig"]}<p class="pf-verdict">{esc(c["verdict"])}</p></div>'
    f'<p class="proof-d">{esc(c["body"])}</p></article>'
    for c in cnpp_proofs
)
cnpp_filters = [("all", "Todos", CNPP_FINDINGS)] + [
    (CNPP_GROUPS[g][0], CNPP_GROUPS[g][2], cnpp_group_counts[g]) for g in CNPP_GROUPS
]
assert [(label, n) for _, label, n in cnpp_filters] == [
    ("Todos", 12), ("Lógicos y procesales", 6), ("Citas y desfase", 3), ("Órganos y multas", 3)]
assert all(n == sum(key == "all" or c["group"] == key for c in cnpp_cards) for key, _, n in cnpp_filters)
cnpp_pills = "".join(
    f'<button class="pill" type="button" data-filter="{key}" aria-pressed="{str(key == CNPP_DEFAULT).lower()}">{label} ({n})</button>'
    for key, label, n in cnpp_filters
)
cnpp_cards_html = "".join(
    f'<article class="card" data-group="{c["group"]}"{"" if CNPP_DEFAULT in ("all", c["group"]) else " hidden"}>'
    f'<p class="card-top"><span class="tag">{esc(c["tag"])}</span><span class="where-pill">{esc(c["pill"])}</span>'
    + ('<span class="count proved"><i class="dab sage"></i>Formalizado en Lean</span>' if c["formal"] else "")
    + f'</p><h4>{esc(c["headline"])}</h4><p class="card-body">{esc(c["body"])}</p>'
    + "".join(f'<blockquote lang="es">«{esc(q).replace(chr(10), "<br>")}»<cite>{esc(where)}</cite></blockquote>' for where, q in c["quotes"])
    + f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div>'
    f'<div><dt>Verificación</dt><dd>Segunda lectura contra el texto vigente{", con enunciado en Lean" if c["formal"] else ""}</dd></div></dl></article>'
    for c in cnpp_cards
)
cnpp_html = (
    '<div class="head">'
    f'<p class="bloque-tag"><b>G</b>Auditoría integral · Código Nacional de Procedimientos Penales ({CNPP_ARTICLES} artículos)</p>'
    f"<h3>Auditoría integral del Código Nacional de Procedimientos Penales: {CNPP_ARTICLES} artículos leídos, {CNPP_FINDINGS} hallazgos con cita textual</h3>"
    f'<p class="stand">Leímos completos los {CNPP_ARTICLES} artículos del Código, {CNPP_CHARS:,} caracteres, en la edición consolidada de la Suprema Corte del {CNPP_EDITION}, '
    f"y extrajimos {CNPP_DEADLINES} plazos y umbrales. De {CNPP_CANDIDATES} inconsistencias candidatas, {CNPP_FINDINGS} resistieron una segunda lectura contra el texto, "
    f"cada una con su cita textual: {cnpp_group_counts['logical_or_procedural']} lógicas o procesales, {cnpp_group_counts['broken_or_misnumbered']} citas o párrafos desfasados y "
    f"{cnpp_group_counts['residual_abolished']} sobre órganos extintos y multas en salarios mínimos. Siete teoremas en Lean fijan el inventario y formalizan "
    f"{len(CNPP_FORMALIZED)} de los hallazgos.</p>"
    "</div>"
    '<div class="strip">'
    f'<div><p class="n">{CNPP_ARTICLES}</p><p class="l">artículos revisados, el Código completo</p></div>'
    f'<div><p class="n">{CNPP_DEADLINES}</p><p class="l">plazos y umbrales extraídos del texto</p></div>'
    f'<div><p class="n">{CNPP_FINDINGS}</p><p class="l">hallazgos verificados en segunda lectura, con cita textual</p></div>'
    f'<div><p class="n">{len(CNPP_THEOREMS)}</p><p class="l">teoremas en Lean, sin pasos pendientes de demostrar</p></div>'
    "</div>"
    '<div class="head sub"><h4>Cuatro hallazgos, en figuras</h4>'
    "<p>Cada figura resume un enunciado formalizado en Lean. Las citas textuales están en las tarjetas de abajo.</p></div>"
    f'<div class="proofs">{cnpp_proofs_html}</div>'
    f'<div class="head sub"><h4>Los {CNPP_FINDINGS} hallazgos, con su cita textual</h4>'
    f'<div class="pills" id="cnpp-filters" role="group" aria-label="Filtrar hallazgos del Código Nacional de Procedimientos Penales">{cnpp_pills}</div></div>'
    f'<div class="cards cpeum-cards" id="cnpp-cards">{cnpp_cards_html}</div>'
    f'<p class="aside">Auditoría estrictamente textual y procesal de los {CNPP_ARTICLES} artículos vigentes: no anticipa cómo resuelven los tribunales penales '
    "una antinomia en un caso concreto. Los teoremas están en "
    f'<a href="{REPO_URL}/blob/main/MxLaw/CnppAuditoria.lean">MxLaw/CnppAuditoria.lean</a> y los hallazgos, con sus citas, en '
    f'<a href="{REPO_URL}/blob/main/reviews/cnpp_audit.json">reviews/cnpp_audit.json</a>.</p>'
)
organ_aria = "Menciones vigentes: " + spanish_list([f'{r["short"]}, {r["n"]}' for r in organ_rows]) + "."
rt_a, rt_m = resico_top["annual"], resico_top["monthly"]
xiii, xv = orphans["XIII"], orphans["XV"]
window_label = f"{ambiguous_years[0]}–{ambiguous_years[-1]}"

# Propuestas de ley: the before/after canvas, then the twenty-five proposals grouped by law
REPO_BLOB = "https://github.com/CoyStan/lean-mexican-law/blob/main/"
PR_TIERS = [("higiene_univoca", "Correcciones unívocas", PR_HYGIENE), ("alternativa_diseno", "Múltiples soluciones", PR_ALTERNATIVES)]
PR_LEAN = sum(p["lean_verified"] for p in pr_hygiene) + len(pr_alternatives)
assert PR_LEAN == 20 and sum(p["lean_verified"] for p in pr_hygiene) == 10


def word_diff(old, new):
    # word-level comparison of the two wordings: what leaves the current text and what enters the proposed one
    a, b = old.split(), new.split()
    out_a, out_b = [], []
    for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if op == "equal":
            out_a.append(esc(" ".join(a[i1:i2])))
            out_b.append(esc(" ".join(b[j1:j2])))
            continue
        if i2 > i1:
            out_a.append(f"<del>{esc(' '.join(a[i1:i2]))}</del>")
        if j2 > j1:
            out_b.append(f"<ins>{esc(' '.join(b[j1:j2]))}</ins>")
    assert any("<del>" in part for part in out_a), old
    return " ".join(out_a), " ".join(out_b)


def pr_articles(article_ids):
    numbers = [re.fullmatch(r"article:(\d+)", a).group(1) for a in article_ids]
    return f"Art. {numbers[0]}" if len(numbers) == 1 else "Arts. " + spanish_list(numbers)


def pr_lean_ref(p):
    if not p.get("lean_ref"):
        return ""
    return f'<p class="prop-ref">Teorema en Lean: {esc(p["lean_ref"])}</p>'


LEAN_BADGE = '<span class="lean-ok">Verificado en Lean</span>'


def pr_fix_card(p):
    old, new = word_diff(p["texto_vigente"], p["texto_propuesto"])
    assert p["check_article"] in p["articles"] and p["check_law"] == p["law_id"], p["id"]
    # a group is one law, except the UMA group: its card names the law its example article comes from
    assert (p["law_group"] == p["law_id"]) != (p is pr_uma), p["id"]
    law = "Ley General de Salud · " if p is pr_uma else ""
    example = "ejemplo: Ley General de Salud, " if p is pr_uma else ""
    return (
        f'<article class="prop fix" id="{p["id"]}" data-law="{p["law_group"]}" data-tier="{p["tier"]}">'
        f'<p class="prop-top"><span class="tier-pill">Corrección unívoca</span>'
        f'<span class="sub-tag">{PR_SUBGROUPS[p["subgroup"]]}</span>'
        f'<span class="where-pill">{law}{pr_articles(p["articles"])}</span>{LEAN_BADGE if p["lean_verified"] else ""}</p>'
        f'<h4>{esc(p["title_es"])}</h4>'
        f'<p class="prop-body">{esc(p["rationale_es"])}</p>'
        f'<div class="diff"><div><p class="diff-k">Texto vigente · {example}{pr_articles([p["check_article"]]).lower()}</p>'
        f'<p class="diff-t" lang="es">{old}</p></div>'
        f'<div><p class="diff-k">Texto propuesto</p><p class="diff-t" lang="es">{new}</p></div></div>'
        f"{pr_lean_ref(p)}</article>"
    )


def pr_option(p, letter):
    tag, title = p[f"option_{letter}_title"].split(" · ", 1)
    assert tag == f"Opción {letter.upper()}", p["id"]
    draft = esc(p[f"redaccion_opcion_{letter}"])
    return (
        f'<div class="opt"><p class="opt-k">{tag}</p><p class="opt-h">{esc(title)}</p>'
        f'<p class="opt-d">{esc(p[f"option_{letter}_es"])}</p>'
        f'<div class="opt-draft"><p class="opt-draft-k">Redacción ilustrativa</p>'
        f'<p class="opt-draft-t" lang="es">{draft}</p></div></div>'
    )


def pr_alt_card(p):
    return (
        f'<article class="prop alt" id="{p["id"]}" data-law="{p["law_group"]}" data-tier="{p["tier"]}">'
        f'<p class="prop-top"><span class="tier-pill">Múltiples soluciones · decisión del Congreso</span>{LEAN_BADGE}</p>'
        f'<h4>{esc(p["law_name"])}</h4>'
        f'<p class="prop-body"><b>Defecto.</b> {esc(p["defect_summary_es"])}</p>'
        f'<div class="alt-vigente"><p class="diff-k">Texto vigente · {esc(p["texto_vigente_ref"])}</p>'
        f'<p class="diff-t" lang="es">{esc(p["texto_vigente"])}</p></div>'
        f'<div class="opts">{pr_option(p, "a")}{pr_option(p, "b")}</div>'
        f"{pr_lean_ref(p)}</article>"
    )


def pr_group(key, g):
    n_fix, n_alt = len(g["hygiene"]), len(g["alternatives"])
    pills = (f'<span class="fix">{n_fix} {"unívoca" if n_fix == 1 else "unívocas"}</span>' if n_fix else "") + (
        f'<span class="alt">{n_alt} con alternativas</span>' if n_alt else "")
    return (
        f'<section class="prop-group" data-law="{key}" aria-labelledby="prop-h-{key}">'
        f'<header class="prop-group-head"><h3 id="prop-h-{key}">{esc(g["label"])}</h3><p class="prop-sum">{pills}</p></header>'
        f'<div class="prop-list">{"".join(pr_fix_card(p) for p in g["hygiene"])}{"".join(pr_alt_card(p) for p in g["alternatives"])}</div>'
        "</section>"
    )


def pr_filter(axis, value, text, pressed=False):
    return f'<button class="pill" type="button" data-axis="{axis}" data-value="{value}" aria-pressed="{str(pressed).lower()}">{esc(text)}</button>'


pr_law_filters = pr_filter("law", "all", f"Todas las leyes ({PR_TOTAL})", True) + "".join(
    pr_filter("law", key, f'{g["short"]} ({len(g["hygiene"]) + len(g["alternatives"])})') for key, g in pr_groups.items())
pr_tier_filters = pr_filter("tier", "all", f"Todos los tipos ({PR_TOTAL})", True) + "".join(
    pr_filter("tier", key, f"{text} ({n})") for key, text, n in PR_TIERS)
rs_a = resico_top["annual"]
ba_readouts = {
    "subsidio": [
        ("rose", f"Caída al rebasar {money(subsidy_limit)}", f"−{money(cliff_drop)} → $0.00", "de sueldo neto mensual por un centavo más de sueldo bruto"),
        ("ochre", "Zona muerta", f"{money(dead_zone)} → $0.00", f"tramo de sueldos brutos que dejan menos neto que ganar {money(subsidy_limit)}"),
        ("prop", "Tramo de desvanecimiento", money(phaseout_width), f"de {money(subsidy_limit)} a {money(phaseout_end)} de sueldo bruto mensual"),
    ],
    "lss36": [
        ("rose", f"Caída al rebasar {money(smg_monthly)}", f"−{money(imss_drop1)} → $0.00", "de neto real de bolsillo por un centavo más de sueldo bruto"),
        ("ochre", "Zona muerta", f"{money(imss_dead1)} → $0.00", f"tramo de sueldos brutos que dejan menos neto que ganar {money(smg_monthly)}"),
        ("prop", "Tramo de desvanecimiento", money(lss36_width), f"de {money(smg_monthly)} a {money(lss36_end)} de sueldo bruto mensual"),
    ],
    "resico": [
        ("rose", f"Caída al rebasar {money(rm_threshold)}", f"−{money(rs_a['drop'])} → $0.00", "de ingreso neto anual por facturar un centavo más"),
        ("ochre", "Zona muerta", f"{money(rs_a['dead'])} → $0.00", f"tramo de ingresos que dejan menos neto que facturar {money(rm_threshold)}"),
        ("prop", "Escalones en la tarifa anual", f"{rm_cliffs_now} → 0", f"con las mismas cinco tasas, de {bps_pct(resico_bands['annual'][0][1])} a {bps_pct(resico_top_bps)}"),
    ],
}
ba_legends = {
    "subsidio": [("rose", "Texto vigente"), ("prop", "Propuesta verificada en Lean"), ("stone", "Ambas coinciden"), ("ochre", "Zona muerta vigente")],
    "lss36": [("rose", "Texto vigente"), ("prop", "Propuesta verificada en Lean"), ("stone", "Ambas coinciden"), ("ochre", "Zona muerta vigente")],
    "resico": [("rose", "Texto vigente"), ("prop", "Propuesta verificada en Lean"), ("ochre", "Zona muerta vigente")],
}
assert list(ba_readouts) == list(ba_legends) == list(ba_views)
# a legend lists a tint only if the chart draws it; every view has exactly one dashed blue proposal
for key, items in ba_legends.items():
    assert {t for t, _ in items} == {r["tint"] for r in ba_views[key]["runs"]} | {"prop", "ochre"}, key


def ba_swatch(tint):
    return '<i class="dash-prop"></i>' if tint == "prop" else f'<i class="dab {tint}"></i>'


def ba_hidden(key):
    return "" if key == BA_DEFAULT else " hidden"


propuestas_html = (
    '<div class="head">'
    '<p class="kicker">Propuestas de ley · Técnica legislativa verificada</p>'
    "<h2>Propuestas de reforma por ley: correcciones unívocas y opciones de diseño</h2>"
    '<p class="stand">Algunos defectos tienen una sola corrección posible: una errata, una cita que apunta al párrafo equivocado o un órgano que '
    "ya no existe. Otros son contradicciones, escalones fiscales o topes que la UMA dejó atrás, con más de una salida, y elegir entre ellas "
    "corresponde al Congreso. "
    f"Las {PR_TOTAL} propuestas están agrupadas por ley, para trabajar una reforma ordenamiento por ordenamiento.</p>"
    "</div>"
    '<div class="strip">'
    f'<div><p class="n">{PR_TOTAL}</p><p class="l">propuestas verificadas contra el texto vigente; {PR_LEAN} con teorema en Lean</p></div>'
    f'<div><p class="n">{PR_HYGIENE}</p><p class="l">correcciones unívocas: citas rotas, erratas, órganos extintos y multas sin desindexar</p></div>'
    f'<div><p class="n">{PR_ALTERNATIVES}</p><p class="l">decisiones con alternativas: Opción A y Opción B</p></div>'
    f'<div><p class="n">{len(pr_groups)}</p><p class="l">ordenamientos agrupados, de la Constitución al Código Fiscal</p></div>'
    "</div>"
    '<div class="prop-key" role="group" aria-label="Cómo leer los colores">'
    '<div class="fix"><b>Verde salvia, barra sólida: corrección unívoca</b>Errata literal, cita rota, órgano extinto o multa aún en salarios mínimos. Hay una sola solución '
    "técnica evidente y no cambia ninguna política pública.</div>"
    '<div class="alt"><b>Ámbar, barra punteada: múltiples soluciones</b>Contradicción, escalón fiscal o tope rezagado donde el Congreso debe elegir entre la '
    "Opción A y la Opción B. Lean demuestra las propiedades de cada diseño formalizado; no recomienda ninguno.</div>"
    "</div>"
    '<div class="canvas ba" data-seed="412">'
    '<svg class="paper" aria-hidden="true"></svg>'
    '<div class="year-row"><div>'
    '<p class="fig-title" id="ba-title"></p>'
    + "".join(
        f'<p class="legend" data-ba="{key}"{ba_hidden(key)}>'
        + "".join(f'<span{" class=" + chr(34) + "prop-k" + chr(34) if tint == "prop" else ""}>{ba_swatch(tint)}{text}</span>' for tint, text in items)
        + "</p>"
        for key, items in ba_legends.items()
    )
    + "</div>"
    '<div class="seg wrap" id="ba-tabs" role="group" aria-label="Elegir comparación">'
    + "".join(
        f'<button type="button" data-tab="{key}" aria-pressed="{str(key == BA_DEFAULT).lower()}">{esc(v["tab"])}</button>'
        for key, v in ba_views.items()
    )
    + "</div></div>"
    '<figure id="ba-chart" class="plot"><svg role="img"></svg></figure>'
    '<p class="fig-note" id="ba-note"></p>'
    "</div>"
    '<p class="callout" id="ba-callout" aria-live="polite"></p>'
    + "".join(
        f'<div class="readout fine tri ba" data-ba="{key}"{ba_hidden(key)}>'
        + "".join(
            f'<div><p class="k">{ba_swatch(tint)}{esc(k)}</p><p class="v">{esc(v)}</p><p class="u">{esc(u)}</p></div>'
            for tint, k, v, u in rows
        )
        + "</div>"
        for key, rows in ba_readouts.items()
    )
    + '<div class="prop-dir">'
    "<h3>Directorio de propuestas</h3>"
    '<div class="filter-row"><p class="filter-k" id="prop-law-k">Por ley</p>'
    f'<div class="pills" id="prop-law-filters" role="group" aria-labelledby="prop-law-k">{pr_law_filters}</div></div>'
    '<div class="filter-row"><p class="filter-k" id="prop-tier-k">Por tipo de reforma</p>'
    f'<div class="pills" id="prop-tier-filters" role="group" aria-labelledby="prop-tier-k">{pr_tier_filters}</div></div>'
    f'<p class="prop-count" id="prop-count" aria-live="polite">Se muestran las {PR_TOTAL} propuestas.</p>'
    "</div>"
    f'<div class="prop-groups" id="prop-groups">{"".join(pr_group(key, g) for key, g in pr_groups.items())}</div>'
    '<p class="prop-empty" id="prop-empty" hidden>Ninguna propuesta combina esos dos filtros. Elige otra ley u otro tipo de reforma.</p>'
    '<p class="aside">El catálogo completo está en '
    f'<a href="{REPO_BLOB}reviews/parches_legislativos.json">reviews/parches_legislativos.json</a> y sus teoremas en '
    f'<a href="{REPO_BLOB}MxLaw/ParchesVerificados.lean">MxLaw/ParchesVerificados.lean</a>. Son material de análisis técnico: describen '
    "redacciones posibles y sus propiedades, sin respaldar ninguna opción de política pública.</p>"
)
assert propuestas_html.count('class="prop fix"') == PR_HYGIENE and propuestas_html.count('class="prop alt"') == PR_ALTERNATIVES
assert propuestas_html.count(LEAN_BADGE) == PR_LEAN
assert len(pr_groups) == 7 and propuestas_html.count('class="prop-group"') == 7 and propuestas_html.count('<i class="dash-prop"></i>') == 2 * len(ba_views)

# Page index: the same entries feed the rail, the sheet and the numbered strip, in page order.
TOC_LAW = [
    ("top", "", "Inicio"),
    ("hallazgos", "1", f"Citas rotas ({confirmed_total})"),
    ("jornada", "2", "Jornada 2027"),
    ("isr", "3", "ISR e IMSS"),
    ("resico", "4", "RESICO"),
    ("aguinaldo", "5", "Aguinaldo y PTU"),
    ("liquidacion", "6", "Liquidación"),
    ("art54", "7", "Artículo 54"),
    ("cff", "8", "Código Fiscal"),
    ("pensiones", "9", "Pensiones y deducciones"),
    ("salario-minimo", "10", "Salario mínimo"),
]
TOC_SPECIAL = [
    ("frontera-salto", "A", "Error de salto"),
    ("frontera-juris", "B", "Jurisprudencia laboral"),
    ("frontera-origen", "C", "Origen oficial (DOF)"),
    ("frontera-linter", "D", "Linter legislativo"),
    ("frontera-cpeum", "E", f"Constitución ({CPEUM_ARTICLES})"),
    ("frontera-amparo", "F", f"Ley de Amparo ({AMPARO_ARTICLES})"),
    ("frontera-cnpp", "G", f"CNPP ({CNPP_ARTICLES})"),
]
TOC_PROPOSALS = [("propuestas", "P", f"Propuestas de ley ({PR_TOTAL})")]
assert len(TOC_LAW) - 1 == 10 and len(STATUTORY_MODULES) == 12 and len(TOC_SPECIAL) == 7
# every entry the scroll-spy follows: the start of the page, the ten findings, the dossier label, its
# seven blocks and the proposals section that closes the page (19 without the start)
assert len(TOC_LAW) + 1 + len(TOC_SPECIAL) + len(TOC_PROPOSALS) == 20


def toc_items(entries):
    return "".join(
        f'<li><a href="#{key}" data-spy="{key}" data-now="{esc(mark + " · " + text if mark and mark != "P" else text)}">'
        + (f"<b>{mark}</b><i> · </i>" if mark and mark != "P" else "")
        + f"<span>{esc(text)}</span></a></li>"
        for key, mark, text in entries
    )


def toc_chips(entries, cls=""):
    return "".join(
        f'<a{cls} href="#{key}" data-spy="{key}" tabindex="-1">{mark or "↑"}</a>' for key, mark, text in entries
    )


toc_html = (
    '<nav class="toc" id="toc" aria-label="Índice de la página">'
    '<div class="toc-bar">'
    '<button class="toc-toggle" id="toc-toggle" type="button" aria-expanded="false" aria-controls="toc-panel">'
    '<span class="toc-word">Índice</span><span class="toc-now" id="toc-now">Inicio</span>'
    '<svg width="12" height="12" viewBox="0 0 12 12" aria-hidden="true" focusable="false">'
    '<path d="M2.5 4.5 6 8l3.5-3.5" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>'
    "</button>"
    f'<div class="toc-strip" id="toc-strip" aria-hidden="true">{toc_chips(TOC_LAW)}<i></i>{toc_chips(TOC_SPECIAL, " class=\"sp\"")}<i></i>{toc_chips(TOC_PROPOSALS, " class=\"pr\"")}</div>'
    "</div>"
    '<div class="toc-panel" id="toc-panel">'
    '<div class="toc-group"><p class="toc-label" id="toc-law">Texto de la ley</p>'
    f'<ul aria-labelledby="toc-law">{toc_items(TOC_LAW)}</ul></div>'
    '<div class="toc-group toc-special">'
    '<a class="toc-label" id="toc-special" href="#frontera" data-spy="frontera" data-now="Apartado especial">'
    "<span>Apartado especial · Corte y DOF</span></a>"
    f'<ul aria-labelledby="toc-special">{toc_items(TOC_SPECIAL)}</ul></div>'
    '<div class="toc-group toc-prop"><p class="toc-label" id="toc-prop">Propuestas de ley</p>'
    f'<ul aria-labelledby="toc-prop">{toc_items(TOC_PROPOSALS[:1])}</ul></div>'
    "</div></nav>"
    '<div class="toc-shade" id="toc-shade" hidden></div>'
)

PAGE = """<!DOCTYPE html>
<html lang="es-MX">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Derecho mexicano en Lean: hallazgos y pruebas formales</title>
<meta name="description" content="__LAWS__ leyes, constituciones y códigos mexicanos verificados (__LAWS_FEDERAL__ federales y __LAWS_STATE__ estatales), con __REFS_INTRA__ remisiones internas y __REFS_CROSS__ entre leyes comprobadas en Lean 4; __DEFECTS__ errores confirmados en el texto vigente y __N_FORMAL__ análisis formales en Lean 4: jornada laboral 2027, ISR e IMSS 2026, RESICO, aguinaldo y PTU, liquidación laboral, artículo 54 constitucional, Código Fiscal, cuotas de pensiones del IMSS y cascada del salario mínimo, más un apartado especial sobre jurisprudencia de la Suprema Corte, el origen oficial de los textos, un linter que simula iniciativas antes de que se voten y auditorías completas de los __CP_ARTICLES__ artículos de la Constitución, los __AM_ARTICLES__ de la Ley de Amparo y los __CN_ARTICLES__ del Código Nacional de Procedimientos Penales. Cierra con __PR_TOTAL__ propuestas de reforma agrupadas por ley.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&amp;family=Newsreader:ital,opsz,wght@0,6..72,400;0,6..72,500;1,6..72,400&amp;display=swap" rel="stylesheet">
<style>__CSS__</style>
</head>
<body>
<svg width="0" height="0" style="position:absolute" aria-hidden="true" focusable="false">
  <defs>
    <filter id="crayon" x="-4%" y="-12%" width="108%" height="124%" color-interpolation-filters="sRGB">
      <feTurbulence type="fractalNoise" baseFrequency="0.09" numOctaves="2" seed="7" result="wobble"/>
      <feDisplacementMap in="SourceGraphic" in2="wobble" scale="4.5" xChannelSelector="R" yChannelSelector="G" result="rough"/>
      <feTurbulence type="fractalNoise" baseFrequency="0.62" numOctaves="2" seed="3" result="grain"/>
      <feColorMatrix in="grain" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -2.1 2.0" result="speckle"/>
      <feComposite in="rough" in2="speckle" operator="in"/>
    </filter>
  </defs>
</svg>

<header class="shell nav">
  <a class="wordmark" href="#top">Derecho mexicano <i>en Lean</i></a>
  <p class="nav-go">
    <a class="nav-link" href="#hallazgos">Saltar a los hallazgos</a>
    <a class="pill special" href="#frontera">Ir al apartado especial</a>
  </p>
</header>
__TOC__

<main id="top">
  <section class="hero">
    <figure class="hero-art">
      <div class="hero-plot" id="hero-plot"><svg role="img" aria-label="Dos lecturas del pago de horas extra parten juntas en 2026, se separan de 2027 a 2029 y vuelven a coincidir en 2030."></svg></div>
      <figcaption>Horas extra por semana que se pagan al doble, según dos lecturas literales de la Ley Federal del Trabajo.</figcaption>
    </figure>
    <div class="hero-text">
      <h1>Verificamos __LAWS__ leyes mexicanas. Esto fue lo que encontramos.</h1>
      <p>Cotejamos el texto vigente de __LAWS__ leyes, reglamentos, constituciones y códigos —__LAWS_FEDERAL__ federales y __LAWS_STATE__ de los __N_STATES__ estados— con las normas a las que remiten. Verificamos __REFS_TOTAL__ remisiones (__REFS_INTRA__ dentro de la misma ley y __REFS_CROSS__ entre leyes distintas) sobre __HIER__ artículos ubicados en su libro, título, capítulo y sección. Confirmamos __DEFECTS__ defectos activos: remisiones a artículos y fracciones derogados o que nunca existieron, una en la Constitución federal y otra, idéntica, en la de Guanajuato.</p>
      <p>Además, formalizamos en Lean 4 —un verificador de demostraciones matemáticas— la reforma laboral que arranca en 2027, el ISR y las cuotas del IMSS de 2026, el régimen RESICO, el aguinaldo y el reparto de utilidades, la liquidación laboral, el tope de sobrerrepresentación del artículo 54 constitucional, las multas del Código Fiscal, las cuotas patronales de pensiones del IMSS y las reglas que cambian un centavo arriba del salario mínimo. Las pruebas señalan dónde el texto admite dos lecturas incompatibles, dónde un centavo más de sueldo o un día más de antigüedad cambia todo el resultado y dónde se sanciona una falta que dejó de existir. Un apartado especial va más allá del texto: lo cruza con jurisprudencia obligatoria de la Suprema Corte, audita su origen en el Diario Oficial, simula una iniciativa antes de que se vote y lee completos los __CP_ARTICLES__ artículos de la Constitución, los __AM_ARTICLES__ de la Ley de Amparo y los __CN_ARTICLES__ del Código Nacional de Procedimientos Penales.</p>
      <div class="pills">
        <a class="pill" href="#hallazgos">Ver los hallazgos ↓</a>
        <a class="pill" href="#jornada">Explorar Jornada 2027</a>
        <a class="pill special" href="#frontera">Apartado especial: Corte y DOF</a>
      </div>
    </div>
  </section>

  <div class="shell">
    <div class="strip five">
      <div><p class="n">__LAWS__</p><p class="l">leyes, constituciones y códigos: __LAWS_FEDERAL__ federales y __LAWS_STATE__ estatales</p></div>
      <div><p class="n">__DEFECTS__</p><p class="l">defectos confirmados en el texto vigente</p></div>
      <div><p class="n">__REFS_TOTAL__</p><p class="l">remisiones verificadas: __REFS_INTRA__ internas y __REFS_CROSS__ entre leyes</p></div>
      <div><p class="n">__HIER__</p><p class="l">artículos con jerarquía de libro, título, capítulo y sección</p></div>
      <div><p class="n">__N_MODULES__</p><p class="l">módulos en Lean 4: __N_HAND__ formales y __LAWS__ de leyes</p></div>
    </div>
  </div>

  <section class="finding shell" id="hallazgos">
    <div class="head">
      <p class="kicker">Hallazgo 1: Remisiones rotas</p>
      <h2>Leyes vigentes remiten a artículos derogados o que nunca existieron</h2>
      <p class="stand">Son __DEFECTS__ defectos confirmados en __N_INSTRUMENTS__ leyes, reglamentos y códigos, agrupados en __N_ALL__ casos, entre __REFS_TOTAL__ remisiones verificadas (__REFS_INTRA__ internas y __REFS_CROSS__ entre leyes). Cada uno fue cotejado contra el texto oficial y el decreto que derogó o reformó la norma citada, y ya no queda ninguna falla entre leyes sin revisar. Aparte, contamos <a href="#organos">__ORG_TOTAL__ menciones a órganos extintos</a>, <a href="#leyes-abrogadas">__ZL_ARTICLES__ artículos que citan leyes abrogadas</a> y __DUP_CONFIRMED__ artículos con el número repetido.</p>
      <div class="pills" id="filters" role="group" aria-label="Filtrar hallazgos">
        <button class="pill" type="button" data-filter="featured" aria-pressed="true">Destacados (__N_FEATURED__)</button>
        <button class="pill" type="button" data-filter="all" aria-pressed="false">Todos (__N_ALL__)</button>
        <button class="pill" type="button" data-filter="federal" aria-pressed="false">Federales (__N_FEDERAL__)</button>
        <button class="pill" type="button" data-filter="state" aria-pressed="false">Estatales (__N_STATE__)</button>
        <button class="pill" type="button" data-filter="repealed" aria-pressed="false">Derogados (__N_REPEALED_FAM__)</button>
        <button class="pill" type="button" data-filter="missing" aria-pressed="false">Inexistentes (__N_MISSING_FAM__)</button>
      </div>
    </div>
    <div class="cards" id="cards">__CARDS__</div>

    <div class="also" id="organos">
      <div class="head">
        <p class="kicker">Además: __ORG_TOTAL__ menciones a órganos extintos</p>
        <h2>__ORG_LAWS__ leyes vigentes todavía nombran a órganos que ya no existen</h2>
        <p class="stand">Un barrido complementario encontró __ORG_TOTAL__ menciones, en artículos vigentes de __ORG_LAWS__ leyes, códigos y reglamentos, a seis órganos federales extintos y al código federal de procedimientos penales abrogado.</p>
      </div>
      <div class="canvas" data-seed="59">
        <svg class="paper" aria-hidden="true"></svg>
        <p class="fig-title">Menciones en artículos vigentes, por órgano extinto o código abrogado</p>
        <figure id="org-chart" class="plot"><svg role="img" aria-label="__ORG_ARIA__"></svg></figure>
        <p class="fig-note">De __ORG_TRIAGED__ menciones revisadas se excluyeron __ORG_ABROGATED__ que están en leyes ya abrogadas y __ORG_HISTORICAL__ en artículos transitorios o de contexto histórico. El barrido se hizo sobre la captura anterior de __ORG_SCAN_LAWS__ leyes.</p>
      </div>
      <div class="minis">__ORG_CARDS__</div>
      <p class="aside">Los artículos transitorios de los decretos de extinción ordenan, por lo general, que estas menciones se entiendan hechas a los órganos sucesores: el conteo mide texto sin actualizar en artículos vigentes, no la invalidez de esas normas ni la falta de atribuciones de ninguna autoridad.</p>

      <div class="also-sub" id="leyes-abrogadas">
        <div class="head">
          <p class="kicker">También: __ZL_TRACKED__ leyes federales abrogadas</p>
          <h2>__ZL_ARTICLES__ artículos vigentes de __ZL_LAWS__ leyes todavía citan leyes que ya no rigen</h2>
          <p class="stand">Buscamos por su nombre __ZL_TRACKED__ leyes federales abrogadas en el corpus actual de __LAWS__ leyes. Las ocho más citadas concentran __ZL_TOP_ARTICLES__ de los __ZL_ARTICLES__ artículos.</p>
        </div>
        __ZL_TABLE__
        <p class="fig-note">Artículos: artículos vigentes que nombran la ley abrogada. Leyes: ordenamientos vigentes donde aparecen. Las otras __ZL_REST__ leyes abrogadas suman __ZL_REST_ARTICLES__ artículos más. Aparte, __ZL_ORPHAN_ARTICLES__ artículos de __ZL_ORPHAN_REGS__ reglamentos siguen citando a la ley abrogada que reglamentaban. Como con los órganos extintos, el conteo mide texto sin actualizar, no la invalidez de esas normas.</p>
        <p class="aside"><strong>__DUP_CONFIRMED__ artículos duplicados en periódicos oficiales.</strong> En __DUP_LAWS__ leyes estatales hay dos artículos vigentes distintos con el mismo número, tal como se publicaron. El Código Penal de Colima tiene dos artículos 275 Bis, uno sobre archivos y otro sobre lesiones a policías; el de Quintana Roo, dos 179 Quáter, uno sobre la sustracción de animales de compañía y otro sobre el uso indebido de suelo. Revisamos las __DUP_TOTAL__ claves repetidas del corpus contra el texto oficial: las otras __DUP_ARTIFACTS__ eran errores de captura.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="jornada">
    <div class="head">
      <p class="kicker">Hallazgo 2: Jornada laboral 2027–2030</p>
      <h2>Dos lecturas literales del artículo 68 de la Ley Federal del Trabajo se separan en 2027 y vuelven a coincidir en 2030</h2>
      <p class="stand">Entre 2027 y 2030, la semana ordinaria baja gradualmente de __ORD_FIRST__ a __ORD_LAST__ horas. El artículo 68 ordena pagar al triple el tiempo extra que exceda «lo establecido en el artículo 66»: ese artículo fija __LITERAL__ horas, pero el transitorio Cuarto fija __CUARTO_SEQ__.</p>
    </div>
    <div class="canvas" data-seed="31">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title">Horas extra por semana que se pagan al doble antes de pagarse al triple</p>
          <p class="legend">
            <span><i class="dab blue"></i>Lectura literal del art. 66</span>
            <span><i class="dab rose"></i>Lectura del transitorio Cuarto</span>
            <span><i class="dab sage"></i>Ambas coinciden</span>
          </p>
        </div>
        <div class="pills" id="year-pills" role="group" aria-label="Elegir año">__YEAR_PILLS__</div>
      </div>
      <figure id="chart"><svg role="img" aria-label="Tope semanal de horas extra a pago doble según cada lectura, de 2026 a 2030. La lectura literal fija __LITERAL__ horas desde 2027. La del transitorio Cuarto fija __CUARTO_SEQ__."></svg></figure>
    </div>
    <p class="callout" id="callout" aria-live="polite"></p>
    <div class="metrics">
      <div class="metric">
        <p class="k"><i class="dab rose" id="m-pay-dab"></i>Brecha en pago de horas extra</p>
        <p class="v" id="m-pay-v"></p>
        <p class="u" id="m-pay-u"></p>
        <p class="d" id="m-pay-d"></p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab stone"></i>Semana comprimida, 4×10 h + 6 h</p>
        <p class="v">8<small>frente a</small>0</p>
        <p class="u">horas extra en una misma semana de 46 horas, en 2027</p>
        <p class="d">Cuatro días de 10 horas y uno de 6 no generan tiempo extra si un acuerdo del artículo 58 redistribuye la semana. Si prevalece el tope diario del artículo 61, generan 8 horas extra.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Dispersión del salario por hora</p>
        <p class="v" id="m-spread-v"></p>
        <p class="u" id="m-spread-u"></p>
        <p class="d">El transitorio Séptimo protege el salario, pero no define cómo calcular la tarifa por hora. Dividir el salario diario entre 8 da un valor; dividir el pago de seis o siete días entre el tope semanal da otros dos. La brecha crece cada año y no desaparece en 2030.</p>
        <div class="steps" id="m-spread-steps">__SPREAD_STEPS__</div>
      </div>
    </div>
  </section>

  <section class="finding shell" id="isr">
    <div class="head">
      <p class="kicker">Hallazgo 3: ISR e IMSS 2026</p>
      <h2>Un centavo más de sueldo bruto reduce el sueldo neto en __ISR_DROP__</h2>
      <p class="stand">En 2026, el subsidio para el empleo descuenta __ISR_SUBSIDY__ del ISR mensual a quien gana hasta __ISR_LIMIT__. Con un centavo más, el descuento desaparece completo. Lean demuestra que todo sueldo entre __ISR_STEP__ y __ISR_DEAD_END__ deja menos dinero neto que el tope. Al restar también la cuota del IMSS aparece un segundo escalón: ganar un centavo más que el salario mínimo deja __NOM_DROP1__ menos de bolsillo.</p>
    </div>
    <div class="canvas" data-seed="38">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title" id="isr-title"></p>
          <p class="legend">
            <span><i class="dab sage"></i>Ganar más deja más</span>
            <span><i class="dab rose"></i>Ganar más deja menos</span>
            <span><i class="dab ochre"></i>Zona muerta</span>
          </p>
        </div>
        <div class="seg" id="isr-mode" role="group" aria-label="Elegir qué se descuenta del sueldo">
          <button type="button" data-mode="isr" aria-pressed="true">Solo ISR</button>
          <button type="button" data-mode="nomina" aria-pressed="false">Nómina real (ISR + IMSS)</button>
        </div>
      </div>
      <div class="pills preset-row" id="isr-pills" data-isr="isr" role="group" aria-label="Elegir sueldo bruto">__ISR_PILLS__</div>
      <div class="pills preset-row" id="nom-pills" data-isr="nomina" role="group" aria-label="Elegir sueldo bruto" hidden>__NOM_PILLS__</div>
      <figure id="isr-chart" class="plot"><svg role="img"></svg></figure>
      <p class="fig-note" id="isr-note"></p>
    </div>
    <p class="callout" id="isr-callout" aria-live="polite"></p>
    <div class="readout" data-isr="isr">
      <div><p class="k">Sueldo bruto mensual</p><p class="v" id="isr-g"></p></div>
      <div><p class="k">ISR según la tarifa</p><p class="v" id="isr-t"></p></div>
      <div><p class="k"><i class="dab ochre"></i>Subsidio al empleo</p><p class="v" id="isr-s"></p></div>
      <div><p class="k"><i class="dab sage"></i>Sueldo neto</p><p class="v" id="isr-n"></p><p class="u" id="isr-w"></p></div>
    </div>
    <div class="readout" data-isr="nomina" hidden>
      <div><p class="k">Sueldo bruto</p><p class="v" id="nom-g"></p><p class="u">mensual, por 30 días</p></div>
      <div><p class="k">ISR neto</p><p class="v" id="nom-i"></p><p class="u">ya con el subsidio al empleo</p></div>
      <div><p class="k"><i class="dab ochre"></i>Cuota IMSS</p><p class="v" id="nom-m"></p><p class="u">cuota obrera del mes</p></div>
      <div><p class="k"><i class="dab sage"></i>Neto real de bolsillo</p><p class="v" id="nom-n"></p><p class="u">bruto menos ISR y cuota</p></div>
    </div>
    <p class="aside">Lean encontró además un escalón de un centavo en la tarifa mensual del Anexo 8 de la Resolución Miscelánea Fiscal 2026: al pasar de __MICRO_LO__ a __MICRO_HI__ de sueldo bruto, el sueldo neto baja un centavo. La cuota fija del décimo renglón se publicó redondeada a __MICRO_FEE__, cuando la continuación exacta del renglón anterior da __MICRO_EXACT__; es la única inversión de ese tipo en toda la tarifa.</p>
  </section>

  <section class="finding shell" id="resico">
    <div class="head">
      <p class="kicker">Hallazgo 4: RESICO</p>
      <h2>En RESICO, facturar un centavo más puede dejar __RS_DROP_A__ menos</h2>
      <p class="stand">El Régimen Simplificado de Confianza cobra a las personas físicas una tasa de __RS_RATE_LO__ a __RS_RATE_HI__ sobre el total de sus ingresos, no sobre el excedente. Cada cambio de tasa es un escalón: hay cuatro en la tabla anual y cuatro en la mensual. Desde 2027, el tope de ingresos del régimen sube de __RS_CAP_2026__ a __RS_CAP_2027__ al año.</p>
    </div>
    <div class="canvas" data-seed="66">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title" id="resico-title"></p>
          <p class="legend">
            <span><i class="dab sage"></i>Facturar más deja más</span>
            <span><i class="dab rose"></i>Facturar más deja menos</span>
            <span><i class="dab ochre"></i>Zona muerta</span>
          </p>
        </div>
        <div class="seg" id="resico-tabs" role="group" aria-label="Elegir tabla de RESICO">__RS_TABS__</div>
      </div>
      <figure id="resico-chart" class="plot"><svg role="img"></svg></figure>
      <p class="fig-note">Pesos, con las tasas de los artículos 113-E (pagos mensuales) y 113-F (cálculo anual) de la Ley del ISR. El ingreso neto solo descuenta el ISR del régimen; no considera gastos ni otros impuestos.</p>
    </div>
    <p class="callout" id="resico-callout" aria-live="polite"></p>
    __RS_STEPS__
    <div class="metrics joined">
      <div class="metric">
        <p class="k"><i class="dab rose"></i>El escalón más alto</p>
        <p class="v">−__RS_DROP_A__</p>
        <p class="u">por facturar $0.01 más en el año</p>
        <p class="d">Quien rebasa __RS_TOP_A__ por un centavo necesita facturar __RS_DEAD_A__ más solo para volver a quedar igual, en __RS_BE_A__. En la tabla mensual, rebasar __RS_TOP_M__ quita __RS_DROP_M__ y la zona muerta mide __RS_DEAD_M__.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Retención en un mes pico</p>
        <p class="v">__RS_LUMPY_RATIO__</p>
        <p class="u">de pagos provisionales con los mismos ingresos anuales</p>
        <p class="d">Facturar __RS_LUMPY_REVENUE__ repartidos en doce meses genera __RS_STEADY__ de pagos provisionales. Facturarlos en un solo mes genera __RS_LUMPY__, aunque el ISR anual es el mismo: __RS_LUMPY_ANNUAL__. La diferencia de __RS_LUMPY_GAP__ se recupera hasta la declaración anual.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab sage"></i>Nuevo tope de $5 millones en 2027</p>
        <p class="v">+$__RS_SAVES_M__<small>millones</small></p>
        <p class="u">de ahorro al año con ingresos de __RS_CAP_2027__ y gastos de 20%</p>
        <p class="d">El decreto publicado en el Diario Oficial el __RS_DOF__ sube el tope de __RS_CAP_2026__ a __RS_CAP_2027__. Con gastos de 20%, RESICO paga __RS_SAVES_2026__ menos de ISR que la tarifa general del artículo 152 en el tope anterior y __RS_SAVES_2027__ menos en el nuevo. Con gastos de 90% ocurre lo contrario: RESICO sale __RS_COSTS_2026__ y __RS_COSTS_2027__ más caro.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="aguinaldo">
    <div class="head">
      <p class="kicker">Hallazgo 5: Aguinaldo, vacaciones y PTU 2026</p>
      <h2>El aguinaldo de ley de quien gana el salario mínimo ya rebasa la exención del ISR por __AG_TAX_G__</h2>
      <p class="stand">La Ley del ISR exenta el aguinaldo hasta por «30 salarios mínimos», pero desde 2016 esa medida se calcula en UMA: __AG_EXEMPT__ en 2026, frente a __AG_LITERAL_G__ si se midiera en salarios mínimos. El aguinaldo de ley, de 15 días, es de __AG_AMOUNT_G__ para quien gana el salario mínimo: __AG_TAX_G__ quedan fuera de la exención, y __AG_TAX_Z__ en la frontera norte.</p>
    </div>
    <div class="canvas" data-seed="73">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title" id="agui-title"></p>
          <p class="legend" data-agui="uma">
            <span><i class="dab sage"></i>Exento: 30 UMA</span>
            <span><i class="dab rose"></i>Base gravable</span>
            <span><i class="dash"></i>Exención con el texto literal</span>
          </p>
          <p class="legend" data-agui="ptu" hidden>
            <span><i class="dab blue"></i>Recién ingresado</span>
            <span><i class="dab sage"></i>Con historial de utilidades</span>
            <span><i class="dash"></i>Participación sin tope</span>
          </p>
        </div>
        <div class="seg" id="agui-tabs" role="group" aria-label="Elegir prestación">__AG_TABS__</div>
      </div>
      <figure id="agui-chart" class="plot"><svg role="img"></svg></figure>
      <p class="fig-note" id="agui-note"></p>
    </div>
    <p class="callout" id="agui-callout" aria-live="polite"></p>
    <div class="metrics">
      <div class="metric">
        <p class="k"><i class="dab rose"></i>Aguinaldo gravado con salario mínimo</p>
        <p class="v wrap">__AG_TAX_G__<small>y</small>__AG_TAX_Z__</p>
        <p class="u">de base gravable en la zona general y en la frontera norte</p>
        <p class="d">El aguinaldo de 15 días es de __AG_AMOUNT_G__ con el salario mínimo general y de __AG_AMOUNT_Z__ en la frontera. Con el texto literal de 30 salarios mínimos, ninguno de los dos generaría base gravable.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Prima vacacional al quinto año</p>
        <p class="v">__PV_FLOOR_5__<small>al día</small></p>
        <p class="u">salario desde el que la prima vacacional mínima rebasa las 15 UMA</p>
        <p class="d">Con 20 días de vacaciones al quinto año, la prima de 25% rebasa la exención de __PV_EXEMPT__ desde un salario de __PV_RATIO__ veces el mínimo. En el primer año, con 12 días, el umbral es de __PV_FLOOR_1__ diarios.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab blue"></i>Brecha de PTU por antigüedad</p>
        <p class="v">+__PTU_GAP__</p>
        <p class="u">con el mismo sueldo de __PTU_SAL__ al mes</p>
        <p class="d">El tope de tres meses de salario deja __PTU_NEW__ al recién ingresado. El promedio de los últimos tres años permite __PTU_SENIOR__ a quien ya recibía utilidades.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="liquidacion">
    <div class="head">
      <p class="kicker">Hallazgo 6: Finiquito, liquidación y prima de antigüedad</p>
      <h2>Renunciar con 14 años de antigüedad paga $0 de prima; con 15, hasta __LQ_JUMP_G__</h2>
      <p class="stand">La Ley Federal del Trabajo paga la prima de antigüedad, de 12 días de salario por año con tope de dos salarios mínimos, a quien renuncia solo si cumplió 15 años de servicio. Al llegar a esa fecha se pagan los 15 años completos. En la frontera norte, el salto llega a __LQ_JUMP_Z__.</p>
    </div>
    <div class="canvas" data-seed="87">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title" id="liq-title"></p>
          <p class="legend" data-liq="step">
            <span><i class="dab blue"></i>Zona general</span>
            <span><i class="dab rose"></i>Frontera norte</span>
            <span><i class="dab ochre"></i>Renuncia sin prima</span>
          </p>
          <p class="legend" data-liq="cruce" hidden>
            <span><i class="dab sage"></i>Exento</span>
            <span><i class="dab rose"></i>Gravable</span>
            <span><i class="dash"></i>Exención de 90 UMA por año</span>
          </p>
        </div>
        <div class="seg" id="liq-tabs" role="group" aria-label="Elegir análisis">__LQ_TABS__</div>
      </div>
      <figure id="liq-chart" class="plot" data-liq="step"><svg role="img"></svg></figure>
      <div data-liq="cruce" hidden>
        <figure id="liq-bars-0" class="plot"><svg role="img"></svg></figure>
        <p class="fig-title sub">__LQ_SUBTITLE__</p>
        <figure id="liq-bars-1" class="plot"><svg role="img"></svg></figure>
      </div>
      <p class="fig-note" id="liq-note"></p>
    </div>
    <p class="callout" id="liq-callout" aria-live="polite"></p>
    <div class="metrics">
      <div class="metric">
        <p class="k"><i class="dab blue"></i>Salto del año 14 al 15</p>
        <p class="v wrap">$0<small>a</small>__LQ_JUMP_G__</p>
        <p class="u">de prima de antigüedad al renunciar, en la zona general</p>
        <p class="d">En la frontera norte el salto es de __LQ_JUMP_Z__. El artículo 162, fracción III, solo paga la prima por renuncia a quien cumplió 15 años de servicio.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab rose"></i>Cruce fiscal en la frontera</p>
        <p class="v">+__LQ_EXCESS__<small>al año</small></p>
        <p class="u">de prima gravable por cada año de servicio</p>
        <p class="d">Solo ocurre en la Zona Libre de la Frontera Norte, donde la prima topada de __LQ_YEAR_Z__ por año rebasa las 90 UMA (__LQ_EXEMPT__). Con el texto literal de 90 salarios mínimos, la exención sería __LQ_EROSION_G__ mayor por año en la zona general y __LQ_EROSION_Z__ en la frontera.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Salarios caídos, juicio de 24 meses</p>
        <p class="v">−__BP_CUT__</p>
        <p class="u">__BP_PCT__% menos con un sueldo de __BP_SAL__ al mes</p>
        <p class="d">Hasta el mes 12 se paga el salario completo. Después, cada mes suma __BP_EXTRA__% de un salario mensual: __BP_CAPPED__ en total, frente a __BP_FULL__ sin tope.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="art54">
    <div class="head">
      <p class="kicker">Hallazgo 7: Artículo 54 constitucional</p>
      <h2>El tope de 8% de sobrerrepresentación da __A54_SEATS__ o __A54_CAP__ curules, según a quién se aplique</h2>
      <p class="stand">La fracción V del artículo 54 impide que un partido tenga un porcentaje de la Cámara de Diputados que exceda en más de ocho puntos su porcentaje de votación nacional. Aplicado a cada partido de una coalición o a la coalición entera, el mismo tope da cifras distintas para la misma votación.</p>
    </div>
    <div class="canvas" data-seed="45">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title">Curules que alcanza una coalición de tres partidos con __A54_PCT__% de la votación</p>
          <p class="legend">
            <span><i class="dab blue"></i>Lectura por partido individual</span>
            <span><i class="dab ochre"></i>Lectura por coalición</span>
            <span><i class="dash"></i>Dos tercios de la Cámara</span>
          </p>
        </div>
        <div class="pills" id="a54-pills" role="group" aria-label="Elegir lectura">
          <button class="pill" type="button" data-reading="both" aria-pressed="true">Ambas lecturas</button>
          <button class="pill" type="button" data-reading="party" aria-pressed="false">Por partido</button>
          <button class="pill" type="button" data-reading="coalition" aria-pressed="false">Por coalición</button>
        </div>
      </div>
      <figure id="a54-chart" class="plot"><svg role="img" aria-label="Escala de __A54_CHAMBER__ curules con una línea en __A54_TWO_THIRDS__, los dos tercios. Con la lectura por partido individual la coalición alcanza __A54_SEATS__ curules; con la lectura por coalición, __A54_CAP__."></svg></figure>
      <p class="fig-note" id="a54-note" aria-live="polite"></p>
    </div>
    <p class="callout"><strong>Un cálculo, no una postura.</strong> Lean demuestra la consecuencia aritmética de las dos lecturas literales de la fracción V y no toma posición jurídica ni política sobre cuál debe aplicarse. El ejemplo es un reparto construido para la prueba, con tres partidos que reúnen __A54_PCT__% de la votación (__A54_PCTS__); no corresponde a ninguna elección real.</p>
    <div class="metrics">
      <div class="metric">
        <p class="k"><i class="dab blue"></i>Misma votación, dos resultados</p>
        <p class="v">__A54_SEATS__<small>frente a</small>__A54_CAP__</p>
        <p class="u">curules para una coalición con __A54_PCT__% de la votación</p>
        <p class="d">Con un tope por partido, los tres partidos obtienen __A54_PARTY_SEATS__ curules sin que ninguno rebase su límite individual. Con un solo tope para el bloque, el máximo es __A54_CAP__: __A54_GAP__ curules menos, por debajo de los dos tercios.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Margen por partido registrado</p>
        <p class="v">__A54_MARGIN__ × k</p>
        <p class="u">curules de margen para una coalición de k partidos</p>
        <p class="d">El 8% de __A54_CHAMBER__ curules son __A54_MARGIN__. En la lectura por partido, cada registro aporta su propio margen: __A54_MARGIN__ curules con un partido, __A54_MARGIN_3__ con tres. En la lectura por coalición, el margen es de __A54_MARGIN__ sin importar cuántos partidos la integren.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab stone"></i>Tope absoluto por partido</p>
        <p class="v">__A54_PARTY_MAX__</p>
        <p class="u">curules por ambos principios, según la fracción IV</p>
        <p class="d">Ninguna de las dos lecturas permite que un solo partido rebase __A54_PARTY_MAX__ curules. En el ejemplo, el partido más grande obtiene __A54_LARGEST__.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="cff">
    <div class="head">
      <p class="kicker">Hallazgo 8: Código Fiscal de la Federación</p>
      <h2>__CFF_YEARS_WORD__ años de multas para infracciones que ya no existen</h2>
      <p class="stand">El artículo 81 del Código Fiscal enumera __N_TILES__ infracciones y el artículo 82 fija sus multas. Dos infracciones se derogaron en __CFF_REPEAL_YEAR__. Sus multas siguen en el texto y sus montos se actualizan por inflación.</p>
    </div>
    <div class="canvas" data-seed="52">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="cff">
        <div>
          <p class="fig-title">Las __N_TILES__ fracciones del artículo 81 del Código Fiscal</p>
          <p class="legend">
            <span><i class="dab sage"></i>Vigentes y con multa (__N_ACTIVE__)</span>
            <span><i class="dab stone"></i>Derogadas, sin multa (__N_REPEALED__)</span>
            <span><i class="dab rose"></i>Derogadas, con multa vigente (__N_ORPHAN__)</span>
          </p>
          <div id="waffle"><svg role="group" aria-label="Fracciones del artículo 81. Elige una para ver su estado."></svg></div>
        </div>
        <div class="inspect" id="inspect" aria-live="polite"></div>
      </div>
    </div>
    <div class="takeaways">
      <div>
        <h3>Dos multas vigentes, sin infracción que sancionar</h3>
        <p>De los __N_BRACKETS__ rangos de multa del artículo 82, exactamente dos castigan fracciones que el artículo 81 derogó el __CFF_REPEAL_DATE__: la fracción XIII conserva una multa de __XIII_LO__ a __XIII_HI__ MXN y la XV, de __XV_LO__ a __XV_HI__ MXN.</p>
      </div>
      <div>
        <h3>Actualizar los montos nunca corregirá el error</h3>
        <p>El Anexo 5 de la Resolución Miscelánea Fiscal ajusta las cantidades por inflación. Lean demuestra que ninguna actualización de montos, sin importar sus cifras, elimina estas dos multas huérfanas: solo una reforma del Congreso puede hacerlo.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="pensiones">
    __PENSIONES__
  </section>

  <section class="finding shell" id="salario-minimo">
    __SALARIO_MINIMO__
  </section>

  <section class="frontera" id="frontera" aria-labelledby="frontera-title">
    <div class="shell">
      <div class="dossier-head">
        <div>
          <p class="badge">Apartado especial · Más allá del texto de la ley</p>
          <h2 id="frontera-title">Frontera judicial y origen oficial</h2>
          <p class="dossier-intro">Los diez hallazgos anteriores revisan lo que dice el texto de las leyes. Este apartado va un paso distinto: cruza esas fórmulas con criterios obligatorios de la Suprema Corte —donde termina la aritmética y empieza el criterio judicial— y audita el origen oficial de los textos frente al Diario Oficial de la Federación. Sigue con un linter que simula una iniciativa antes de que se vote y cierra con tres lecturas completas: los __CP_ARTICLES__ artículos de la Constitución, los __AM_ARTICLES__ de la Ley de Amparo y los __CN_ARTICLES__ del Código Nacional de Procedimientos Penales.</p>
        </div>
        <nav class="strata" aria-label="Contenido del apartado especial">
          <div class="stratum top">
            <p class="s-k">Norma suprema y leyes procesales</p>
            <p class="s-t">La Constitución, la Ley de Amparo y el Código Nacional de Procedimientos Penales, leídos completos</p>
            <p class="s-b"><a class="pill" href="#frontera-cpeum">E · Constitución (__CP_ARTICLES__)</a><a class="pill" href="#frontera-amparo">F · Ley de Amparo (__AM_ARTICLES__)</a><a class="pill" href="#frontera-cnpp">G · CNPP (__CN_ARTICLES__)</a></p>
          </div>
          <div class="stratum">
            <p class="s-k">Criterio judicial</p>
            <p class="s-t">Jurisprudencia obligatoria de la Suprema Corte frente a la letra de la ley</p>
            <p class="s-b"><a class="pill" href="#frontera-salto">A · Error de salto</a><a class="pill" href="#frontera-juris">B · Intereses y pensiones</a></p>
          </div>
          <div class="stratum mid">
            <p class="s-k">Texto de la ley</p>
            <p class="s-t">Lo que revisan los <a href="#hallazgos">hallazgos 1 a 10</a></p>
          </div>
          <div class="stratum">
            <p class="s-k">Origen oficial</p>
            <p class="s-t">El Diario Oficial y los periódicos estatales frente al texto consolidado</p>
            <p class="s-b"><a class="pill" href="#frontera-origen">C · Origen oficial</a></p>
          </div>
          <div class="stratum pre">
            <p class="s-k">Antes de votar</p>
            <p class="s-t">Las iniciativas, simuladas sobre el corpus antes de publicarse</p>
            <p class="s-b"><a class="pill" href="#frontera-linter">D · Linter de iniciativas</a></p>
          </div>
        </nav>
      </div>

      <article class="bloque" id="frontera-salto">
        <div class="head">
          <p class="bloque-tag"><b>A</b>Criterio judicial · Proporcionalidad tributaria</p>
          <h3>El «error de salto» de la Suprema Corte frente a las leyes vigentes</h3>
          <p class="stand">La jurisprudencia __ST_TESIS__ del Pleno (registro digital __ST_REG__) declaró contrarias al artículo 31, fracción IV, de la Constitución las tarifas en las que cambiar de rango eleva el impuesto en mayor proporción que dentro del rango anterior. Formalizamos ese criterio como una regla comprobable —ganar más nunca debe dejar menos— y la probamos contra cuatro regímenes vigentes.</p>
        </div>
        <div class="canvas" data-seed="94">
          <svg class="paper" aria-hidden="true"></svg>
          <p class="fig-title">Cuánto baja el ingreso neto por ganar o facturar un centavo más, en cada régimen</p>
          <p class="legend">
            <span><i class="dab sage"></i>Cambio de renglón sin salto</span>
            <span><i class="dab rose"></i>Caída demostrada</span>
          </p>
          <figure id="salto-chart" class="plot"><svg role="img" aria-label="__ST_ARIA__"></svg></figure>
          <p class="fig-note">Pesos, en escala logarítmica: cada marca del eje vale diez veces la anterior, para que un centavo y doce mil pesos quepan en la misma figura. Las caídas del ISR, el subsidio y el IMSS son de 2026; las de RESICO valen para 2026 y 2027.</p>
        </div>
        <div class="takeaways">
          <div>
            <h4>Tarifa marginal continua = inmune por teorema</h4>
            <p>Si la tasa nueva solo grava el excedente y la cuota fija continúa con exactitud el renglón anterior, ganar más nunca deja menos: Lean lo demuestra para cualquier umbral y cualquier par de tasas menores a 100%. La tarifa del artículo 96 de la Ley del ISR lo cumple en __ST_CLEAN__ de sus __ST_BOUNDS__ cambios de renglón. El único salto es de un centavo, al pasar de __MICRO_LO__ a __MICRO_HI__, y viene de una cuota fija redondeada.</p>
          </div>
          <div>
            <h4>Tasa sobre el total = error de salto garantizado</h4>
            <p>Si al rebasar un umbral la tasa mayor se aplica a todo el ingreso, el salto es inevitable en cuanto la diferencia de tasas, aplicada al umbral, supera un centavo. Lean lo demuestra en general y los __ST_RESICO_STEPS__ escalones de RESICO cumplen esa condición: el más alto quita __RS_DROP_M__ en el pago mensual y __RS_DROP_A__ en el cálculo anual.</p>
          </div>
        </div>
        <p class="aside"><strong>Hasta dónde llega la prueba.</strong> Probar el salto matemático no sustituye una sentencia: decidir si un régimen opcional (RESICO) o un subsidio viola la Constitución corresponde a los tribunales.</p>
      </article>

      <article class="bloque" id="frontera-juris">
        <div class="head">
          <p class="bloque-tag"><b>B</b>Criterio judicial · Trabajo y seguridad social</p>
          <h3>Cuando una jurisprudencia cambia por completo la fórmula de la ley</h3>
          <p class="stand">En dos temas, la Segunda Sala de la Suprema Corte fijó una fórmula distinta de la que resulta de leer la ley al pie de la letra. Lean calcula ambas lecturas al centavo: en los salarios vencidos de un juicio laboral de cinco años difieren por __JL_FIVE_GAP__ con un sueldo de __BP_SAL__ al mes; en el tope de las pensiones del ISSSTE, por __IS_GAP__ al mes.</p>
        </div>
        <div class="canvas" data-seed="101">
          <svg class="paper" aria-hidden="true"></svg>
          <div class="year-row">
            <div>
              <p class="fig-title" id="juris-title"></p>
              <p class="legend" data-juris="interes">
                <span><i class="dash"></i>Sin tope (antes de 2012)</span>
                <span><i class="dab rose"></i>Compuesto mensual (lectura literal rechazada)</span>
                <span><i class="dab sage"></i>Interés simple (jurisprudencia)</span>
              </p>
              <p class="legend" data-juris="issste" hidden>
                <span><i class="dab stone"></i>Texto literal: 10 salarios mínimos</span>
                <span><i class="dab sage"></i>Jurisprudencia: 10 UMA</span>
              </p>
            </div>
            <div class="seg wrap" id="juris-tabs" role="group" aria-label="Elegir jurisprudencia">__JL_TABS__</div>
          </div>
          <div class="pills preset-row" id="juris-pills" data-juris="interes" role="group" aria-label="Elegir meses de juicio">__JL_PILLS__</div>
          <figure id="juris-chart" class="plot" data-juris="interes"><svg role="img"></svg></figure>
          <figure id="juris-bars" class="plot" data-juris="issste" hidden><svg role="img"></svg></figure>
          <p class="fig-note" id="juris-note"></p>
        </div>
        <p class="callout" id="juris-callout" aria-live="polite"></p>
        <div class="readout fine" data-juris="interes">
          <div><p class="k"><i class="dash"></i>Sin tope</p><p class="v" id="jl-u"></p><p class="u">regla anterior a 2012</p></div>
          <div><p class="k"><i class="dab rose"></i>Compuesto mensual</p><p class="v" id="jl-c"></p><p class="u">lectura literal rechazada</p></div>
          <div><p class="k"><i class="dab sage"></i>Interés simple</p><p class="v" id="jl-s"></p><p class="u">jurisprudencia obligatoria</p></div>
          <div><p class="k">Diferencia entre lecturas</p><p class="v" id="jl-g"></p><p class="u" id="jl-gu"></p></div>
        </div>
        <div class="readout fine" data-juris="issste" hidden>
          <div><p class="k"><i class="dab stone"></i>Texto literal</p><p class="v">__IS_SMG__</p><p class="u">al mes, con 10 salarios mínimos</p></div>
          <div><p class="k"><i class="dab sage"></i>Jurisprudencia</p><p class="v">__IS_UMA__</p><p class="u">al mes, con 10 UMA</p></div>
          <div><p class="k">Diferencia mensual</p><p class="v">−__IS_GAP__</p><p class="u">−__IS_PCT__% del tope literal</p></div>
          <div><p class="k">En 20 años</p><p class="v">−$__IS_MILLIONS__ millones</p><p class="u">con años de 360 días</p></div>
        </div>
        <p class="aside">Lean compara aquí dos fórmulas, no dos casos: el cálculo no determina lo que corresponde a ninguna persona en un juicio o en una pensión concreta.</p>
      </article>

      <article class="bloque" id="frontera-origen">
        <div class="head">
          <p class="bloque-tag"><b>C</b>Origen oficial · Antes del análisis</p>
          <h3>Origen oficial (Nivel 0): el DOF frente al texto consolidado</h3>
          <p class="stand">Todo análisis supone que el texto revisado es el que se publicó. Para comprobarlo, cotejamos dos decretos del Diario Oficial de la Federación (DOF), del __L0_DATES__, contra el texto consolidado de la Suprema Corte, y contamos las marcas editoriales en las __L0_LAWS__ leyes del corpus.</p>
        </div>
        <div class="strip trio">
          <div><p class="n">__L0_MATCH__</p><p class="l">cláusulas de los decretos del DOF coinciden palabra por palabra con el texto consolidado de la Suprema Corte, igual que __L0_TRANS__ transitorios</p></div>
          <div><p class="n">__L0_SIC__</p><p class="l">artículos conservan erratas oficiales marcadas «(SIC)», en __L0_SIC_LAWS__ leyes: __L0_SIC_PCT__% de las __L0_LAWS__</p></div>
          <div><p class="n">__L0_NDE__</p><p class="l">artículos llevan notas editoriales «N. DE E.» de la Suprema Corte, en __L0_NDE_LAWS__ leyes</p></div>
        </div>
        <div class="cards">__L0_CARDS__</div>
        <p class="aside">De las __L0_LAWS__ ediciones del corpus, __L0_RECENT__ son de 2025–2026 y __L0_OLD__ son anteriores a 2020; la más antigua, del __L0_OLDEST_DATE__, es la __L0_OLDEST_TITLE__. Los decretos cotejados son las notas __L0_CODES__ del DOF. Una marca «(SIC)» o una nota «N. DE E.» no invalida ninguna norma: indica que el texto consolidado reproduce la publicación oficial tal como salió.</p>
      </article>

      <article class="bloque" id="frontera-linter">
        <div class="head">
          <p class="bloque-tag"><b>D</b>Antes de votar · Linter legislativo</p>
          <h3>Simular una iniciativa en Lean antes de aprobarla evita errores en cascada</h3>
          <p class="stand">El linter aplica el parche de una reforma sobre el grafo de las __LAWS__ leyes y sobre las reglas fiscales y de nómina ya formalizadas, antes de que el Congreso vote. Señala las citas que quedarían rotas entre leyes y los efectos fiscales que la iniciativa no menciona.</p>
        </div>
        <div class="canvas" data-seed="108">
          <svg class="paper" aria-hidden="true"></svg>
          <div class="year-row">
            <div>
              <p class="fig-title" id="linter-title"></p>
              <p class="legend" data-linter="aguinaldo">
                <span><i class="dab sage"></i>Exento: __AG_EXEMPT__ (30 UMA)</span>
                <span><i class="dab rose"></i>Base gravable</span>
                <span><i class="dash"></i>Exención vigente</span>
              </p>
              <p class="legend" data-linter="replays" hidden>
                <span><i class="dab stone"></i>Parche del decreto</span>
                <span><i class="dab rose"></i>Cita rota que detecta el linter</span>
                <span><i class="dab sage"></i>Parche conjunto sin citas rotas</span>
              </p>
            </div>
            <div class="seg wrap" id="linter-tabs" role="group" aria-label="Elegir simulación">__BL_TABS__</div>
          </div>
          <figure id="linter-chart" class="plot" data-linter="aguinaldo"><svg role="img"></svg></figure>
          <div class="cards replays" data-linter="replays" hidden>__BL_CARDS__</div>
          <p class="fig-note" id="linter-note"></p>
        </div>
        <p class="callout" id="linter-callout" aria-live="polite"></p>
        <div class="readout fine tri" data-linter="aguinaldo">
          <div><p class="k"><i class="dab rose"></i>Base gravable con salario mínimo</p><p class="v">__BL_TIMES_G__</p><p class="u">más base gravable en la zona general: de __AG_TAX_G__ a __BL_TAX_G__. En la frontera norte, __BL_TIMES_Z__</p></div>
          <div><p class="k"><i class="dab ochre"></i>Factor de integración del IMSS</p><p class="v">__BL_FACTOR_NOW__ → __BL_FACTOR_BILL__</p><p class="u">en el primer año de servicio; el escalón del artículo 36 de la Ley del Seguro Social en __BL_STEP__ se ahonda de <span class="nb">−__BL_CLIFF_NOW__</span> a <span class="nb">−__BL_CLIFF_BILL__</span> al mes</p></div>
          <div><p class="k"><i class="dab blue"></i>Tope de 25 UMA</p><p class="v">−__BL_CAP_SHIFT__</p><p class="u">al mes: el sueldo que alcanza el tope de cotización baja de __BL_CAP_NOW__ a __BL_CAP_BILL__</p></div>
        </div>
        <p class="aside" data-linter="aguinaldo">El art. 96, párrafo 1, de la LISR impide retener ISR a quien en el mes solo percibe un salario mínimo general; la prueba mide la base gravable del art. 93, fr. XIV, y aplica plenamente desde un centavo arriba del mínimo.</p>
        <p class="aside" data-linter="replays" hidden>Cualquiera puede repetir estas simulaciones, o revisar otra propuesta de reforma, con el linter de <a href="https://github.com/CoyStan/lean-mexican-law" style="color:var(--ink);text-decoration-color:var(--line-2);text-underline-offset:3px;">el repositorio</a> (tools/lint_bill.py).</p>
      </article>

      <article class="bloque" id="frontera-cpeum">
        __CPEUM__
      </article>

      <article class="bloque" id="frontera-amparo">
        __AMPARO__
      </article>

      <article class="bloque" id="frontera-cnpp">
        __CNPP__
      </article>
    </div>
  </section>

  <section class="finding shell propuestas" id="propuestas">
    __PROPUESTAS__
  </section>

  <section class="shell alcance" id="alcance">
    <div class="head">
      <p class="kicker">Alcance</p>
      <h2>Qué demuestra Lean y qué no</h2>
      <p class="stand">Una prueba formal garantiza que la conclusión se sigue de las premisas. No garantiza que las premisas sean el derecho vigente ni dice cómo debe interpretarse.</p>
    </div>
    <div class="epi" role="table" aria-label="Qué certifica el núcleo de Lean y qué queda fuera">
      <div class="epi-head" role="row"><span role="columnheader">Tema</span><span role="columnheader" class="yes">Lo certifica el núcleo de Lean</span><span role="columnheader" class="no">Queda fuera: criterio humano o judicial</span></div>
      __EPI_ROWS__
    </div>
  </section>

  <footer class="shell">
    <div class="colophon">
      <div>
        <p>Fuentes: textos consolidados de la Suprema Corte de Justicia de la Nación, decretos publicados en el Diario Oficial de la Federación y en los periódicos oficiales de los estados, anexos de la Resolución Miscelánea Fiscal 2026, la UMA 2026 del INEGI, los salarios mínimos 2026 de la CONASAMI y jurisprudencia del Semanario Judicial de la Federación.</p>
        <p>Lean comprueba __REFS_INTRA__ remisiones dentro de la misma ley y __REFS_CROSS__ entre leyes distintas en las __LAWS__ leyes del corpus. Los __N_MODULES__ módulos compilan en Lean __LEAN_VERSION__ sin ningún «sorry» (paso pendiente de demostrar) ni axiomas adicionales (<a href="#alcance" style="color:var(--ink);text-decoration-color:var(--line-2);text-underline-offset:3px;">qué demuestra Lean y qué no</a>); los __N_FORMAL__ análisis formales tampoco usan atajos de cómputo fuera del núcleo verificador. Un barrido complementario contó además __UMA_ARTICLES__ artículos vigentes en __UMA_LAWS__ leyes (__UMA_FEDERAL__ federales y __UMA_STATE__ estatales) que aún remiten al salario mínimo en lugar de la UMA.</p>
        <p>Proyecto en desarrollo: comentarios, correcciones y sugerencias son bienvenidos en <a href="https://github.com/CoyStan/lean-mexican-law" style="color:var(--ink);text-decoration-color:var(--line-2);text-underline-offset:3px;">el repositorio</a>, donde seguimos ampliando la cobertura de leyes y análisis formales.</p>
      </div>
      <p class="right">Investigación en curso con fines informativos. No constituye asesoría legal ni fiscal, ni una determinación sobre la vigencia de ninguna norma.</p>
    </div>
  </footer>
</main>
<script>__JS__</script>
</body>
</html>
"""

assert cff_years == 13 and window_label == "2027–2029" and bp_months == 24
for key, _, _ in TOC_LAW + TOC_SPECIAL + TOC_PROPOSALS + [("frontera", "", "")]:
    assert PAGE.count(f'id="{key}"') == 1, key
tokens = {
    "__CSS__": CSS,
    "__TOC__": toc_html,
    "__JS__": JS.replace("__DATA__", data_json),
    "__CARDS__": "".join(card_html(c) for c in cards),
    "__YEAR_PILLS__": year_pills,
    "__SPREAD_STEPS__": spread_steps,
    "__LAWS__": str(summary["laws"]),
    "__LAWS_FEDERAL__": str(summary["federal_laws"]),
    "__LAWS_STATE__": str(summary["state_laws"]),
    "__REFS_INTRA__": f"{summary['references_intra_law']:,}",
    "__REFS_CROSS__": f"{summary['references_cross_law']:,}",
    "__REFS_TOTAL__": f"{summary['references']:,}",
    "__HIER__": f"{summary['units_with_hierarchy']:,}",
    "__N_STATES__": str(STATE_JURISDICTIONS),
    "__N_HAND__": str(len(HAND_MODULES)),
    "__ZL_TRACKED__": str(ZL_TRACKED),
    "__ZL_ARTICLES__": str(ZL_ARTICLES),
    "__ZL_LAWS__": str(ZL_LAWS),
    "__ZL_TOP_ARTICLES__": str(ZL_TOP_ARTICLES),
    "__ZL_REST__": NUMBER_WORD[len(zl_laws) - len(ZL_TOP)].lower(),
    "__ZL_REST_ARTICLES__": str(ZL_ARTICLES - ZL_TOP_ARTICLES),
    "__ZL_ORPHAN_ARTICLES__": str(ZL_ORPHAN_ARTICLES),
    "__ZL_ORPHAN_REGS__": str(ZL_ORPHAN_REGS),
    "__ZL_TABLE__": zl_table_html,
    "__DUP_CONFIRMED__": str(DUP_CONFIRMED),
    "__DUP_LAWS__": str(DUP_LAWS),
    "__DUP_TOTAL__": str(DUP_TOTAL),
    "__DUP_ARTIFACTS__": str(DUP_ARTIFACTS),
    "__EPI_ROWS__": epi_html,
    "__L0_LAWS__": str(L0_LAWS),
    "__ORG_SCAN_LAWS__": str(ORG_SCAN_LAWS),
    "__SALARIO_MINIMO__": smc_section_html,
    "__UMA_FEDERAL__": str(UMA_SCAN_FEDERAL),
    "__UMA_STATE__": str(UMA_SCAN_STATE),
    "__DEFECTS__": str(confirmed_total),
    "__N_FORMAL__": str(len(FORMAL_MODULES)),
    "__N_MODULES__": str(n_modules),
    "__PR_TOTAL__": str(PR_TOTAL),
    "__PROPUESTAS__": propuestas_html,
    "__LEAN_VERSION__": lean_version,
    "__UMA_ARTICLES__": str(UMA_SCAN_ARTICLES),
    "__UMA_LAWS__": str(UMA_SCAN_LAWS),
    "__N_INSTRUMENTS__": str(n_instruments),
    "__N_REPEALED_FAM__": str(n_repealed),
    "__N_MISSING_FAM__": str(n_missing),
    "__ISR_PILLS__": isr_pills,
    "__NOM_PILLS__": nom_pills,
    "__NOM_DROP1__": money(imss_drop1),
    "__RS_TABS__": resico_tabs,
    "__AG_TABS__": agui_tabs,
    "__AG_EXEMPT__": money(agui_exempt),
    "__AG_AMOUNT_G__": money(ag_g["amount"]),
    "__AG_AMOUNT_Z__": money(ag_z["amount"]),
    "__AG_TAX_G__": money(ag_g["taxable"]),
    "__AG_TAX_Z__": money(ag_z["taxable"]),
    "__AG_LITERAL_G__": money(ag_g["literal"]),
    "__PV_FLOOR_1__": money(prima_floor[1]),
    "__PV_FLOOR_5__": money(prima_floor[5]),
    "__PV_EXEMPT__": money(prima_exempt),
    "__PV_RATIO__": PRIMA_RATIO,
    "__PTU_GAP__": pesos(ptu_gap),
    "__PTU_SAL__": pesos(ptu_sal),
    "__PTU_NEW__": pesos(ptu_new),
    "__PTU_SENIOR__": pesos(ptu_senior),
    "__LQ_TABS__": liq_tabs,
    "__ST_TESIS__": SALTO_TESIS,
    "__ST_REG__": SALTO_REGISTRO,
    "__ST_ARIA__": esc(SALTO_ARIA),
    "__ST_CLEAN__": str(art96_clean),
    "__ST_BOUNDS__": str(len(art96_boundaries)),
    "__ST_RESICO_STEPS__": NUMBER_WORD[resico_steps_checked].lower(),
    "__JL_TABS__": juris_tabs,
    "__JL_PILLS__": juris_pills,
    "__JL_FIVE_GAP__": money(jl_five_gap),
    "__IS_SMG__": pesos(issste_m_smg),
    "__IS_UMA__": pesos(issste_m_uma),
    "__IS_GAP__": pesos(issste_m_gap),
    "__IS_PCT__": ISSSTE_PCT,
    "__IS_MILLIONS__": ISSSTE_GAP_MILLIONS,
    "__L0_DATES__": l0_dates[0].replace(" de 2026", "") + " y del " + l0_dates[1],
    "__L0_MATCH__": f"{l0_dof['substantive_clauses_exact_match']}/{l0_dof['substantive_clauses_checked']}",
    "__L0_TRANS__": f"{l0_dof['transitional_articles_exact_match']} de {l0_dof['transitional_articles_checked']}",
    "__L0_SIC__": f"{L0_SIC:,}",
    "__L0_SIC_LAWS__": str(L0_SIC_LAWS),
    "__L0_SIC_PCT__": L0_SIC_PCT,
    "__L0_NDE__": f"{L0_NDE:,}",
    "__L0_NDE_LAWS__": str(L0_NDE_LAWS),
    "__L0_RECENT__": str(L0_RECENT),
    "__L0_OLD__": str(L0_OLD),
    "__L0_OLDEST_DATE__": spanish_date(L0_OLDEST_ISO),
    "__L0_OLDEST_TITLE__": esc(L0_OLDEST_TITLE),
    "__L0_CODES__": L0_CODES,
    "__L0_CARDS__": level0_cards_html,
    "__CPEUM__": cpeum_html,
    "__CP_ARTICLES__": str(CPEUM_ARTICLES),
    "__AMPARO__": amparo_html,
    "__AM_ARTICLES__": str(AMPARO_ARTICLES),
    "__CNPP__": cnpp_html,
    "__CN_ARTICLES__": str(CNPP_ARTICLES),
    "__PENSIONES__": pen_section_html,
    "__BL_TABS__": linter_tabs,
    "__BL_CARDS__": linter_cards_html,
    "__BL_TIMES_G__": bill_g["times"],
    "__BL_TIMES_Z__": bill_z["times"],
    "__BL_TAX_G__": money(bill_g["taxable"]),
    "__BL_FACTOR_NOW__": BL_FACTOR_NOW,
    "__BL_FACTOR_BILL__": BL_FACTOR_BILL,
    "__BL_STEP__": money(smg_step),
    "__BL_CLIFF_NOW__": money(bl_cliff[AGUI_DAYS]),
    "__BL_CLIFF_BILL__": money(bl_cliff[BILL_DAYS]),
    "__BL_CAP_SHIFT__": money(bl_cap_shift),
    "__BL_CAP_NOW__": money(bl_cap[AGUI_DAYS]),
    "__BL_CAP_BILL__": money(bl_cap[BILL_DAYS]),
    "__LQ_SUBTITLE__": esc(LIQ_SUBTITLE),
    "__LQ_JUMP_G__": money(lq_g["jump"]),
    "__LQ_JUMP_Z__": money(lq_z["jump"]),
    "__LQ_EXCESS__": money(zlfn_excess),
    "__LQ_YEAR_Z__": money(lq_z["per_year"]),
    "__LQ_EXEMPT__": money(severance_exempt),
    "__LQ_EROSION_G__": money(lq_g["erosion"]),
    "__LQ_EROSION_Z__": money(lq_z["erosion"]),
    "__BP_CUT__": pesos(bp_cut),
    "__BP_PCT__": str(BP_CUT_PCT),
    "__BP_SAL__": pesos(bp_salary),
    "__BP_EXTRA__": str(BP_EXTRA_PCT),
    "__BP_CAPPED__": pesos(bp_capped),
    "__BP_FULL__": pesos(bp_full),
    "__RS_STEPS__": resico_steps,
    "__RS_DROP_A__": money(rt_a["drop"]),
    "__RS_TOP_A__": money(rt_a["threshold"]),
    "__RS_DEAD_A__": money(rt_a["dead"]),
    "__RS_BE_A__": money(rt_a["be"]),
    "__RS_TOP_M__": money(rt_m["threshold"]),
    "__RS_DROP_M__": money(rt_m["drop"]),
    "__RS_DEAD_M__": money(rt_m["dead"]),
    "__RS_RATE_LO__": bps_pct(resico_bands["annual"][0][1]),
    "__RS_RATE_HI__": bps_pct(resico_top_bps),
    "__RS_CAP_2026__": money(resico_ceiling[2026]),
    "__RS_CAP_2027__": money(resico_ceiling[2027]),
    "__RS_LUMPY_RATIO__": LUMPY_RATIO,
    "__RS_LUMPY_REVENUE__": money(lumpy_revenue),
    "__RS_STEADY__": money(steady_provisional),
    "__RS_LUMPY__": money(lumpy_provisional),
    "__RS_LUMPY_ANNUAL__": money(lumpy_annual_tax),
    "__RS_LUMPY_GAP__": money(lumpy_provisional - steady_provisional),
    "__RS_SAVES_M__": RESICO_SAVES_MILLIONS,
    "__RS_DOF__": RESICO_DOF_DATE,
    "__RS_SAVES_2026__": money(resico_vs[2026]["saves"]),
    "__RS_SAVES_2027__": money(resico_vs[2027]["saves"]),
    "__RS_COSTS_2026__": money(resico_vs[2026]["costs"]),
    "__RS_COSTS_2027__": money(resico_vs[2027]["costs"]),
    "__ORG_TOTAL__": str(ORGAN_TOTAL),
    "__ORG_LAWS__": str(ORGAN_LAWS),
    "__ORG_ARIA__": esc(organ_aria),
    "__ORG_TRIAGED__": str(organs_audit["total_rows_triaged"]),
    "__ORG_ABROGATED__": str(ORGAN_EXCLUDED_ABROGATED),
    "__ORG_HISTORICAL__": str(ORGAN_EXCLUDED_HISTORICAL),
    "__ORG_CARDS__": organ_cards_html,
    "__ISR_DROP__": money(cliff_drop),
    "__ISR_SUBSIDY__": money(flat_subsidy),
    "__ISR_LIMIT__": money(subsidy_limit),
    "__ISR_STEP__": money(step_gross),
    "__ISR_DEAD_END__": money(break_even_minus_1),
    "__MICRO_LO__": money(micro_lo),
    "__MICRO_HI__": money(micro_hi),
    "__MICRO_FEE__": money(isr_brackets[9]["fee"]),
    "__MICRO_EXACT__": micro_exact,
    "__A54_SEATS__": str(coalition_seats),
    "__A54_CAP__": str(coalition_cap),
    "__A54_GAP__": str(seat_gap),
    "__A54_PCT__": str(coalition_pct),
    "__A54_PCTS__": spanish_list([f"{p['pct']}%" for p in coalition]),
    "__A54_PARTY_SEATS__": spanish_list([str(p["seats"]) for p in coalition]),
    "__A54_CHAMBER__": str(chamber),
    "__A54_TWO_THIRDS__": str(two_thirds),
    "__A54_MARGIN__": str(margin_seats),
    "__A54_MARGIN_3__": str(margin_seats * len(coalition)),
    "__A54_PARTY_MAX__": str(party_max),
    "__A54_LARGEST__": str(max(p["seats"] for p in coalition)),
    "__CFF_YEARS_WORD__": "Trece",
    "__CFF_REPEAL_YEAR__": str(CFF_REPEAL_YEAR),
    "__CFF_REPEAL_DATE__": CFF_REPEAL_DATE,
    "__N_ALL__": str(len(cards)),
    "__N_FEATURED__": str(n_featured),
    "__N_FEDERAL__": str(n_federal),
    "__N_STATE__": str(n_state),
    "__ORD_FIRST__": str(ordinary[2026]),
    "__ORD_LAST__": str(ordinary[2030]),
    "__LITERAL__": str(literal_66),
    "__CUARTO_SEQ__": ", ".join(str(cuarto[y]) for y in reform_years[:-1]) + f" y {cuarto[reform_years[-1]]}",
    "__N_TILES__": str(len(cff_tiles)),
    "__N_ACTIVE__": str(cff_counts["active"]),
    "__N_REPEALED__": str(cff_counts["repealed"]),
    "__N_ORPHAN__": str(cff_counts["orphan"]),
    "__N_BRACKETS__": str(len(brackets)),
    "__XIII_LO__": xiii["lo"], "__XIII_HI__": xiii["hi"],
    "__XV_LO__": xv["lo"], "__XV_HI__": xv["hi"],
}
page = PAGE
for token, value in tokens.items():
    assert token in page, token
    page = page.replace(token, value)
leftover = re.findall(r"__[A-Z0-9_]+__", page)
assert not leftover, leftover
# reader-facing page: no viewport-height layout, no local paths, no fixed-width type (the needles are
# split so this script passes the same scan)
for banned in ("100" + "vh", "/ho" + "me/", "mono" + "space", "<co" + "de"):
    assert banned not in page, banned

out = docs_dir / "index.html"
out.write_text(page, "utf8")
print(f"Wrote {out} ({out.stat().st_size:,} bytes)")
