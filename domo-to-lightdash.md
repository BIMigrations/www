---
title: Domo to Lightdash Migration, Automated
crumb: Domo to Lightdash
heading: "Domo to Lightdash migration, <em>automated.</em>"
description: Move Domo to Lightdash without rebuilding by hand. DataSets, Beast Modes and cards become Lightdash models, metrics, charts and dashboards, compared.
lead: "Move a Domo dashboard to Lightdash without rebuilding cards by eye. Our automated migration tool reads the Domo estate, writes Lightdash models, metrics, charts, spaces and dashboards, uploads them to your Lightdash project and compares the figures against Domo."
permalink: /domo-to-lightdash/
parent_title: Platforms
parent_url: /platforms/
accent: amber
hero_ctas: true
service:
  name: Domo to Lightdash migration
  type: BI platform migration
glance:
  - label: Code first
    title: Models and charts as files
    text: Lightdash works from YAML in a project. The migration writes that project, so your BI lives in version control from day one.
  - label: Repeatable
    title: Re-run to update
    text: Uploading again updates what the first upload made, so a migration can run in waves without duplicating work.
  - label: Parity
    title: Figures compared
    text: Each chart's figures are compared between Domo and Lightdash, and every difference is listed with a possible cause.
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
  - title: Write the Lightdash project
    text: Models with a dimension per column and a metric per measure, one chart file per card, and dashboards with tabs and filters.
  - title: Upload and prove parity
    text: The project is uploaded to Lightdash, which validates it, and the figures are compared chart by chart against Domo.
  - title: Cut over in waves
    text: Business areas move one wave at a time, with Domo kept live until each wave is signed off.
faqs:
  - q: Does BI Migrations migrate Domo to Lightdash today?
    a: Yes. Lightdash is a working destination of our automated migration tool. It writes a Lightdash project from a Domo estate, uploads it, and reports on every chart it could and could not build.
  - q: What does the migration actually produce?
    a: A Lightdash project. Models hold your datasets with a dimension for each column and a metric for each measure, Beast Modes become metrics or dimensions, each Domo card becomes a chart, and each page becomes a dashboard with its tabs and filters.
  - q: Where does the data live?
    a: Lightdash queries your warehouse. Today the data lands in Amazon Redshift and the Lightdash project is pointed at it. Domo's DataFlows are converted to SQL so the logic travels with the data.
  - q: Is it safe to upload?
    a: The upload sends an access token and a warehouse password to Lightdash, so the tool refuses a plain http address on another machine. Passwords are never written into the project files.
  - q: How do you check the numbers?
    a: The tool asks Lightdash the same question each Domo card asks and compares the figures. When they differ, the report gives a possible cause, such as a source table that changed after it was read.
  - q: Do you need access to our Domo instance?
    a: Not to start. The free estate scan works from a read-only metadata export, with a mutual NDA as standard. Scoped, read-only access is only needed later, and it is agreed in writing.
last_modified_at: 2026-12-07 08:01:57 -0500
---

Lightdash suits teams that already keep their data models in code. The hard part of getting there from Domo is the years of cards and Beast Modes that nobody wants to retype as YAML. We do that part by machine: **the Domo estate is read, translated once into open specifications, and written out as a Lightdash project**, uploaded and compared against Domo.

## Domo to Lightdash *at a glance*

{% include cards.html items=page.glance %}

## What we *migrate*

| In Domo | In Lightdash |
|---|---|
| DataSets | Models, with a dimension per column |
| Magic ETL and SQL DataFlows | SQL behind the models |
| Beast Modes | Metrics and dimensions |
| Cards | Charts |
| Pages and dashboards | Dashboards, with tabs and filters |
| Collections of content | Spaces |
| PDP policies | Not migrated yet, and named in the report so you can plan for it |

The [Domo to Power BI concept guide](/migration-guides/domo-to-power-bi/) goes deeper on the Domo side; Lightdash follows the same mapping logic.

## How a Domo to Lightdash migration *works*

{% include cards.html items=page.steps numbered=true %}

## What to know *before you start*

Lightdash charts come from its own chart types. A Domo card that has no Lightdash equivalent, or that depends on a calculation Lightdash cannot express, is listed in the report with the reason, so you see the gap before you cut over and not after. The same goes for number formats, row limits and sort orders that differ between the two tools. Row-level security is the largest gap today: Domo PDP policies are not rebuilt in Lightdash yet, so plan access control as its own step.

## Who this is *for*

Teams leaving Domo that already run, or want to run, dbt and Git, and want BI that behaves like the rest of their code. If you are comparing destinations, the [Domo to Power BI page](/domo-to-power-bi/) and the [Domo to Superset page](/domo-to-superset/) show the same estate on the other options. Because it also lands as [open specifications](/open-specifications/), the choice is not final.

## Domo to Lightdash *FAQs*

{% include faq.html items=page.faqs %}

## Related

- [Domo migration](/platforms/domo/): everything we read from a Domo instance
- [Domo to Superset](/domo-to-superset/): the other open-source destination
- [Estate assessment](/services/estate-assessment/): size and shrink the estate before you move it
- [Price the exit before you renew Domo](/insights/domo-renewal-exit-price/): the inventory to run before the renewal date
