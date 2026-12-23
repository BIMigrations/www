---
title: Domo migration
crumb: Domo
heading: "Leave Domo. <em>Keep</em> every answer."
description: "DataSets, DataFlows, Beast Modes, cards and PDP policies: read, translated into open specifications, and regenerated natively on the BI platform you choose."
permalink: /platforms/domo/
accent: amber
related:
  - label: Migration service
    title: Domo to Power BI migration
    text: The dedicated page for the route we're asked about most.
    url: /domo-to-power-bi/
    link: Domo to Power BI
  - label: Migration guide
    title: Domo to Power BI concept mapping
    text: Beast Modes, DataFlows and PDP policies mapped concept by concept.
    url: /migration-guides/domo-to-power-bi/
    link: Read the guide
  - label: Service
    title: Estate assessment
    text: Find out what's in your Domo instance, and what's still used, before you plan the move.
    url: /services/estate-assessment/
last_modified_at: 2026-12-07 08:01:57 -0500
---

Moving to Power BI? See our dedicated page on **[Domo to Power BI migration](/domo-to-power-bi/)**. Prefer an open-source destination? See [Domo to Superset](/domo-to-superset/) and [Domo to Lightdash](/domo-to-lightdash/).

Domo estates grow quickly: a connector here, a Magic ETL there, a Beast Mode copied into a dozen cards with slightly different logic. Moving off Domo by rebuilding cards by eye means re-deriving all of it. We read it instead.

## What we *read*

- **DataSets**: schemas, connector configuration and refresh schedules.
- **DataFlows**: Magic ETL and SQL DataFlows, including the order they depend on each other.
- **Beast Modes**: every calculated field, and every card that uses it.
- **Cards and pages**: chart types, filters, drill paths and layout.
- **PDP policies**: who is allowed to see which rows.
- **Usage**: card and page views, so dormant content can be retired rather than migrated.

## How it *translates*

| Domo | Open specification | On the target (e.g. Power BI) |
|---|---|---|
| DataSet | SQL model | Table in the semantic model |
| Magic ETL / SQL DataFlow | SQL, Airflow and Python | Warehouse pipeline or Power Query |
| Beast Mode | Metric definition (YAML) | DAX measure or calculated column |
| Card | Visual definition (JSON) | Report visual |
| Page | Dashboard definition (JSON) | Report page |
| PDP policy | Access policy (YAML) | Row-level security role |

## Where the *care* goes

Most of a Domo estate converts with no analyst in the loop. The work that needs an engineer tends to sit in a few places:

- **Beast Modes that mix row-level and aggregate logic.** These are split into the right mix of calculated columns and measures, then parity-tested. [Where a FIXED Beast Mode bites in DAX](/insights/beast-mode-fixed-to-dax/).
- **Near-duplicate Beast Modes.** Copies that drifted apart are flagged, so owners can agree on one definition instead of migrating five.
- **Dedupe steps in Magic ETL.** Domo's docs don't say how ties resolve, so a SQL rebuild has to choose a rule. [The tiebreaker explained](/insights/magic-etl-dedupe-tiebreaker/).
- **Fiscal calendars and date granularity.** These become an explicit date table rather than platform settings.
- **Refresh timing.** A DataFlow can start when its input lands, while a scheduled Power BI refresh runs at a slot. [Decide each dashboard's freshness first](/insights/domo-triggers-vs-power-bi-clock/).
- **Drill paths.** These are rebuilt as hierarchies or drill-through on the target.

{% include cards.html items=page.related %}
