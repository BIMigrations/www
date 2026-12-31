---
title: Retire before you migrate
heading: "Retire <em>before</em> you migrate."
description: The cheapest dashboard to migrate is the one nobody opens. How to use usage evidence to shrink a BI estate before it moves to a new platform.
author: amy-loomis
image: /assets/img/og/retire-before-you-migrate.png
last_modified_at: 2026-12-27 10:18:28 -0500
---

Every BI estate collects clutter. A dashboard built for a project that finished. A copy made "just to try something". A report the one person who used it left behind two reorganizations ago. On a single platform, this clutter mostly costs attention. In a migration (say, [Tableau to Power BI](/tableau-to-power-bi/) or [Domo to Power BI](/domo-to-power-bi/)) it costs real money, because every object moved is an object someone has to translate, test and support.

## Start with *evidence*

Rationalization goes wrong when it's based on opinion. Everyone thinks their dashboards are essential. The answer is to put evidence in front of the people who decide:

- **When was it last opened, and by how many people?**
- **Who owns it?** Is that person still here?
- **What depends on it?** Does anything else read this dataset?
- **Is there a near-identical version?** Which one do people actually use?

A read-only scan of platform metadata and usage answers most of these questions without anyone opening a dashboard.

Check what your inventory tool does to the usage numbers before you trust them. Domo's help page for its [Governance Datasets connector](https://domo.com/docs/s/article/360056318074) warns that using it makes the owner of the access token show in the Activity Logs as having visited every card and dashboard every day. If you collect your inventory that way, take that account out of the counts before you call anything dormant.

## Four kinds of *clutter*

1. **Dormant content**: not opened in a long time. I would look back over a full year, so the annual reports show up, and check for scheduled emails, alerts and embeds, which can use a dashboard nobody opens.
2. **Duplicates**: copies that have drifted apart in small, unexplained ways.
3. **Conflicting metrics**: several definitions of the same business term, giving different answers.
4. **Orphaned data**: datasets and pipelines that no longer feed anything anyone looks at.

## Retire, consolidate, migrate

Each candidate gets one of three outcomes:

- **Retire**: no longer needed. It stays in the open specifications, so nothing is truly lost and it can be brought back.
- **Consolidate**: merge duplicates and agree on one definition for each metric.
- **Migrate**: used and needed, so it goes into the migration backlog.

Because retired items remain as specifications, owners are more willing to let things go. The decision can be reversed without an archaeology project.

## Why it *matters*

A smaller estate is quicker to migrate, cheaper to run and easier to secure. It also gives people fewer conflicting answers, which is often the benefit they notice most.

Rationalization is part of every [estate assessment](/services/estate-assessment/) and [full migration](/services/full-migration/), and it's worth doing even if you're staying put. [More on rationalization](/services/rationalization/).

If you are pricing a migration, [a dashboard count is the wrong basis for the estimate](/insights/dashboard-count-is-the-wrong-estimate/).

If a Domo renewal is coming up, [price the exit before you sign](/insights/domo-renewal-exit-price/).

And whatever is left to move, move it once: [nobody should migrate twice](/insights/nobody-should-migrate-twice/).

And once you know what is staying, [pick a rule for the changes people keep making in the old platform](/insights/the-old-dashboards-keep-changing/).

Then decide what finished means. I would say [a migration is done when the old tool goes quiet](/insights/a-migration-is-done-when-the-old-tool-goes-quiet/).

And if you want the whole sequence in one place, [here is the order the decisions go in](/insights/bi-migration-approach-in-order/).

If you came from Domo, the question under all of this is where the data and the transformations will live. I wrote that one up in [Domo was your data warehouse. Name the new one first.](/insights/domo-was-your-warehouse/)

*Updated 2026-12-24: added Domo's warning about how its Governance Datasets connector shows up in usage logs.*

*Updated 2026-12-27: added what to check before calling something dormant.*
