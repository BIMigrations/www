---
title: Full migration
heading: "The whole estate. <em>Rebuilt natively.</em>"
lead: "From first scan to final cutover: your BI estate translated into open specifications and regenerated natively on the BI platform you choose, with parity proved along the way."
description: "End-to-end BI migration: your estate translated into open specifications and regenerated natively on your chosen BI platform, with parity proved."
permalink: /services/full-migration/
service:
  name: BI platform migration
  type: BI platform migration
phases:
  - title: Scan
    text: A read-only crawl inventories the estate and its usage.
  - title: Rationalize
    text: Owners retire dormant and duplicated content before anything moves.
  - title: Translate
    text: The estate becomes open specifications in your repository.
  - title: Regenerate
    text: Our automated migration tool produces native artifacts on the target BI platform.
  - title: Prove
    text: Parity tests compare every metric against the source.
  - title: Cut over
    text: Wave by wave, with sign-off and the source kept live until sign-off.
last_modified_at: 2026-12-28 12:02:30 -0500
---

A full migration takes your estate from the platform you're leaving to the one you've chosen, with the numbers proved to match before anyone switches over. The routes we run most often are [Domo to Power BI](/domo-to-power-bi/) and [Tableau to Power BI](/tableau-to-power-bi/).

## How a migration *runs*

{% include cards.html items=page.phases numbered=true %}

The reasoning behind that sequence is in [the decisions, in the order that works](/insights/bi-migration-approach-in-order/). The last step has its own test: a migration is [done when the old tool goes quiet](/insights/a-migration-is-done-when-the-old-tool-goes-quiet/), not when the last dashboard is rebuilt.

## Delivered in *waves*

We don't move everything at once. The estate is grouped into waves by business area and dependency. Each wave is translated, regenerated, tested and cut over on its own, so users move in manageable groups and early waves shape the later ones.

Changes made on the source during the migration are picked up by a re-scan and carried into the specifications, so there's no long development freeze.

## Where people *matter*

Around 78% of a typical BI estate, including data models and dashboards, is converted by our automated migration tool with no analyst in the loop. Our engineers spend their time on the rest: unusual calculations, business logic nobody wrote down, and the conversations about what a metric should mean. Everything is tracked in one backlog, so you can always see what's automated, what's in progress and what's proved.

## What you *keep*

- **Open specifications** in your repository: the platform-neutral record of your estate.
- **Native artifacts** on your chosen BI platform, built the way your own team would build them.
- **A parity report** for every migrated metric, [kept after cutover](/insights/parity-report-should-outlive-migration/) so a later change to the model has something to be tested against.
- **A lineage graph** from every dashboard back to its source columns.
- **A cutover runbook** for each wave.

Not sure of the size yet? Start with an [estate assessment](/services/estate-assessment/). Want to work alongside us? See [engagement models](/services/engagement-models/).
