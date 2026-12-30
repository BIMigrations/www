---
title: "Domo was your data warehouse. Name the new one first."
heading: "Domo hid your <em>warehouse</em>. A migration makes you name it."
description: "Domo bundles storage, ETL and dashboards in one product. In Power BI, where data and transforms live is a choice. Make it before you move a card."
author: amy-loomis
image: /assets/img/og/domo-was-your-warehouse.png
date: 2026-12-17 07:30:00 -0500
last_modified_at: 2026-12-25 10:02:22 -0500
---

Ask a Domo customer where their data warehouse is and you may get a pause. Often there isn't a separate one. The data comes in through connectors, gets reshaped in Magic ETL, sits in DataSets, and feeds the cards, all in one product. That was the appeal.

[Domo's own ETL page says so](https://www.domo.com/data-integration/etl) in a customer's words. It quotes a CTO saying they "didn't have to go find a visualization tool, an ETL tool, a cloud data warehouse, and spend all that money and effort integrating it all together." The quote is marketing, and it is also accurate about how the product feels to use: three jobs, one login.

My position: that bundling is the thing you are really migrating away from, and it is the part most migration plans do not mention. Power BI is built for the last job. It has [dataflows](https://learn.microsoft.com/en-us/power-bi/transform-model/dataflows/dataflows-introduction-self-service) that can take on some of the first two, but where the data and the transforms live is now a choice, and you have to name it.

## The question Domo let you skip

In Domo, nobody had to decide where transformed data would live or which engine would run the transformation. Those decisions were made by buying the product. In a Power BI estate, they are open.

A Power BI semantic model has to get its data from somewhere. Inside the model, the transformation tool is Power Query. Microsoft is plain about where that gets hard. [In its star schema guidance](https://learn.microsoft.com/en-us/power-bi/guidance/star-schema), a box marked Important says you must use Power Query to prepare the source data, "which might be challenging when you have large data volumes or you need to implement advanced concepts like slowly changing dimensions." Then the recommendation for when you hit those challenges: "first develop a data warehouse and Extract, Transform, and Load (ETL) processes to periodically load the data warehouse. Your semantic model can then connect to the data warehouse."

Read that as a migration planner. Microsoft is telling you that once volumes or history get serious, a Power BI estate should sit on top of a warehouse. If you came from Domo, you may not have one.

Choosing something other than Power BI does not get you out of this. Superset describes itself as querying data from [a SQL datastore or data engine](https://github.com/apache/superset#readme), and Lightdash setup begins by [connecting your data warehouse](https://docs.lightdash.com/integrations/connect-project). A move from [Domo to Superset](/domo-to-superset/) or from [Domo to Lightdash](/domo-to-lightdash/) needs that home for the data before the first chart can read anything.

## What this does to the plan

Picture a team with 400 Magic ETL dataflows and no warehouse. The migration plan lists dashboards, Beast Modes and PDP policies. It says "dataflows: convert." Convert into what? If the answer is "we will work that out," the dashboards will be ready before there is anything for them to read.

Three things hang on the answer.

**Who builds and maintains the transformations.** Magic ETL is drag and drop, and a good part of your flows were probably built by analysts, not engineers. Microsoft's decision guide for Fabric splits on skill: Spark in Python, Scala or R points to a Lakehouse, T-SQL points to a Warehouse. Pick a home and you also pick which skills your team needs to keep the flows alive. That is a hiring and training question, not a tooling one.

**What shape the data takes.** Domo cards often read wide, flat DataSets. Microsoft notes that data from an extract is "likely" denormalized, and that Power BI models work best with dimension tables for filtering and grouping and fact tables for summarizing. Someone has to do that reshaping, once, in one place. If every report author does it in their own Power Query steps, you rebuild the sprawl you were trying to leave.

**When the data is ready.** Trigger-based refresh in Domo and scheduled refresh in Power BI behave differently, which I covered in [Domo runs when the data arrives](/insights/domo-triggers-vs-power-bi-clock/). Pipeline orchestration is part of the same decision. A warehouse with a load schedule has to line up with a semantic model refresh schedule, and somebody owns that alignment.

## "Where" is the first workstream, not the last

I would put the destination decision ahead of the first wave, for a plain reason: everything downstream inherits it. The dashboards depend on the model, the model depends on the tables, and the tables depend on where the flows run. Choose late, and you either stall or choose by default, which usually means whichever tool the first person to build a flow happened to know.

[Our Domo to Power BI page](/domo-to-power-bi/) says DataFlows are translated into SQL models and scheduled pipelines, usually in your data warehouse, or into Power Query where that is a better fit. That sentence only works if there is a warehouse to be in, so the first thing to settle is which of those two paths your estate takes.

In Fabric, Microsoft says Warehouse and Lakehouse both keep data in Delta format in OneLake. I am not telling you which to pick; the decision guide is the right place to start, and your existing skills are the strongest input. I am telling you to pick before you plan waves.

## A short list to settle first

1. Where will cleaned, joined data live after Domo? Name the system and the owner.
2. Which engine runs the transformations, and who on your team can maintain it?
3. Which flows are really reshaping for reporting, and which are doing something else (writing back, feeding an app)? The second kind may not belong near Power BI at all, and the [storage mode choice](/insights/power-bi-storage-mode-before-migrating/) depends on the answer.
4. Which of your 400 flows still run for someone? [Retire the rest first](/insights/retire-before-you-migrate/), so you do not rebuild pipelines that feed nothing.

The fourth question needs an inventory. The [estate assessment](/services/estate-assessment/) starts with a free scan from a read-only metadata export, which inventories your DataSets, DataFlows, Beast Modes, cards and pages. Whether a flow still runs for someone is a question for Domo's own run history and usage records, and for the flow's owner.

Domo hid the warehouse by making it part of the furniture. Migration is the day you have to carry it out of the room and decide where it goes.

*Updated 2026-12-23: narrowed two statements. Microsoft's warehouse recommendation is for large volumes and advanced needs, not every model.*

*Updated 2026-12-24: added that Power BI has dataflows of its own.*

*Updated 2026-12-30: an earlier version said the free estate scan reports usage. I could not confirm that, so take usage from your old platform's own records.*
