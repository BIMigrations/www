---
title: Domo to Superset Migration, Automated
crumb: Domo to Superset
heading: "Domo to Apache Superset migration, <em>automated.</em>"
description: Move Domo to Apache Superset without rebuilding cards by hand. Cards, Beast Modes and filters become charts and dashboards, with every figure compared.
lead: "Move a Domo dashboard to Apache Superset without rebuilding cards by eye. Our automated migration tool reads the Domo estate, turns DataSets, Beast Modes, cards, pages and filters into Superset datasets, charts and dashboards, and compares the figures against Domo before you switch."
permalink: /domo-to-superset/
parent_title: Platforms
parent_url: /platforms/
accent: amber
hero_ctas: true
service:
  name: Domo to Apache Superset migration
  type: BI platform migration
glance:
  - label: Open source
    title: No per-seat BI license
    text: Superset is open source, with no license fee per viewer. You run it yourself or use a hosted service, which may charge per user.
  - label: Parity
    title: Figures compared
    text: Each chart's figures are compared between Domo and Superset, and every difference is listed with a possible cause.
  - label: Honest
    title: Gaps stated, not hidden
    text: What the tool could not build is named chart by chart in the report, so nothing disappears quietly.
  - label: Yours
    title: Open specifications
    text: The estate also lands in your repository as open specifications, so a later move does not start from zero.
steps:
  - title: Scan your Domo instance
    text: A read-only metadata export inventories every DataSet, DataFlow, Beast Mode, card, page and PDP policy, with usage.
  - title: Retire what nobody uses
    text: Dormant cards and duplicated Beast Modes are flagged, so owners can retire them before they are migrated.
  - title: Translate to open specifications
    text: DataSets and DataFlows become SQL, Beast Modes become metric definitions, and cards and pages become dashboard definitions.
  - title: Generate and import into Superset
    text: The tool writes Superset datasets, charts and dashboards as an import bundle and loads it into your Superset.
  - title: Prove parity
    text: Figures are compared chart by chart and the dashboard is opened in a browser to check it draws. Differences come with a stated cause.
  - title: Cut over in waves
    text: Business areas move one wave at a time, with Domo kept live until each wave is signed off.
faqs:
  - q: Does BI Migrations migrate Domo to Apache Superset today?
    a: Yes. Superset is a working destination of our automated migration tool. It builds Superset datasets, charts and dashboards from a Domo estate and reports on every chart it could and could not build.
  - q: What happens to Beast Modes?
    a: They become SQL expressions in the Superset dataset or chart. A function with no supported equivalent stops that one chart from being built, and the report names the function, so you decide what to do with it.
  - q: Where does the data live?
    a: Superset reads from a warehouse, not from Domo. Today the data lands in Amazon Redshift, and Superset is pointed at it. Domo's DataFlows are converted to SQL so the logic travels with the data.
  - q: How do you check the numbers?
    a: The tool asks Superset the same question each Domo card asks and compares the figures. When they differ, the report says why when it can, for example that the source table changed after it was read, or that Domo picks an arbitrary row among ties.
  - q: What happens to Domo row-level security (PDP)?
    a: PDP policies are applied in Superset as roles and row-level security rules, in a separate step reported on its own. Roles are created empty and an administrator adds the members, so access is a deliberate decision. The effect of the rules is not yet compared with Domo's, so test each role before cutover.
  - q: Do you need access to our Domo instance?
    a: Not to start. The free estate scan works from a read-only metadata export, with a mutual NDA as standard. Scoped, read-only access is only needed later, and it is agreed in writing.
last_modified_at: 2026-12-07 08:01:57 -0500
---

Superset is where a lot of teams land when they want out of per-seat BI pricing and are happy to run a modern, open tool. The hard part is never Superset. It is the years of cards and calculations in Domo. We do that part by machine: **the Domo estate is read, translated once into open specifications, and written out as Superset datasets, charts and dashboards**, then compared against Domo.

## Domo to Superset *at a glance*

{% include cards.html items=page.glance %}

## What we *migrate*

| In Domo | In Superset |
|---|---|
| DataSets | Datasets, backed by tables in your warehouse |
| Magic ETL and SQL DataFlows | SQL behind the datasets |
| Beast Modes | SQL expressions, metrics and calculated columns |
| Cards | Charts |
| Pages and dashboards | Dashboards, with tabs and layout |
| Page filters and selectors | Dashboard filters |
| PDP policies | Roles and row-level security rules |

The [Domo to Power BI concept guide](/migration-guides/domo-to-power-bi/) goes deeper on the Domo side; Superset follows the same mapping logic.

## How a Domo to Superset migration *works*

{% include cards.html items=page.steps numbered=true %}

## What to know *before you start*

Superset's semantic layer is light. It defines metrics and columns on one dataset and does not relate datasets to each other. A Domo card that reads several DataSets is not built, and the report says so for that card, so you can decide whether to join the data first. Time grains and top-N settings that Superset draws differently are listed, not guessed. These are the questions a good migration answers in writing, and the report does.

## Who this is *for*

Teams leaving Domo who want an open-source destination, teams already running Superset for other work, and teams comparing Superset with Power BI. If you are weighing that last choice, the [Domo to Power BI page](/domo-to-power-bi/) shows what the same estate looks like on the other side. Because your estate also lands as [open specifications](/open-specifications/), the choice is not final.

## Domo to Superset *FAQs*

{% include faq.html items=page.faqs %}

## Related

- [Domo migration](/platforms/domo/): everything we read from a Domo instance
- [Domo to Power BI](/domo-to-power-bi/): the destination most teams ask about first
- [Estate assessment](/services/estate-assessment/): size and shrink the estate before you move it
- [Price the exit before you renew Domo](/insights/domo-renewal-exit-price/): the inventory to run before the renewal date
- [How to test an automated Domo migration](/insights/test-an-automated-domo-migration/): what to ask any vendor
