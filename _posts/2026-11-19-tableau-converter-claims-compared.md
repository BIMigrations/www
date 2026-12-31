---
title: "How much of a Tableau to Power BI migration can be automated?"
heading: "A migration tool says <em>80%.</em> Of what?"
description: Vendor pages quote 60 to 90 percent and count different things. What eight of them say, and how to get a number for your own Tableau workbooks.
author: amy-loomis
image: /assets/img/og/tableau-converter-claims.png
last_modified_at: 2026-12-31 14:05:27 -0500
---

Open three Tableau to Power BI migration listings in three tabs and you will see three numbers. One promises "75–90% migration." One "automates 60-80% of the migration process." One "automates 80% of the conversion work." They look comparable. They are not, because none of them says how the percentage is counted.

I read eight vendor pages and listings, plus Microsoft's migration guidance and a Microsoft community blog guide. Here is what they say, and what a buyer should ask before any of those numbers goes into a business case.

## How much of a Tableau to Power BI migration can be automated?

Nobody I read has published a figure you can plan with. The headline claims for automated conversion run from 60 to 90 percent, and they count different things.

My answer is that the share depends on your workbooks. You learn it by running a converter over them and counting two things: what it converted, and how much of that still matched Tableau's numbers afterward. Data sources, calculated fields and dashboards are what vendors most often say they convert. Press hardest on level-of-detail expressions, table calculations and row-level security, which most of the pages below never mention.

## What are the claims, side by side?

Quotes are exact. I read every page below on 24 and 25 October 2026, re-checked the figures on 18 November and read them again on 28 December. Listings change, so check the date.

| Approach | The headline claim | What the page says it converts | Price |
|---|---|---|---|
| Pulse Convert | "One-click 75–90% migration Guaranteed" | A .twbx file in, a Power BI file out. LOD, table calcs, parameters and security: not stated | Listed as "Starts at $0.001/year"; offers a free proof of concept on 5 dashboards |
| DataFactZ migration agent | "automates 60-80% of the migration process" and "75% automated calculation accuracy on first pass" | PBIP/TMDL artifacts and semantic models; AI-assisted DAX for LOD, table calcs and parameters. Layout and security: not stated | $1,500 |
| Kanerika FLIP | "automates 80% of the conversion work" | Connections, relationships, calculated fields to DAX (LOD expressions included), row-level security, dashboards with matching charts and filters. Table calcs and parameters: not stated | Not stated; says large estates with complex calculated fields "can take 3 to 5 months" |
| MAQ Software | No percentage | An assessment that inventories workbooks and converts LOD measures to DAX, plus a base report that mirrors the Tableau layout and a gap summary | Assessment described as free |
| KPI Partners | "Up to 70% reduction in cost" | Sorts content into 100% migrated, partially migrated or unsupported, without saying which objects fall in which bucket | Assessment free |
| Genpact | "Eliminates the need for manual conversion" | "Reports", with no detail on calculations, LOD, parameters or security | Not stated |
| BIChart | "Lower migration project costs by up to 80%" | Workbooks, data sources, dashboards, visuals. Calculations and security: not mentioned | Contact the vendor |
| Manual rebuild, per Microsoft's guidance | None | A staged plan: requirements, proof of concept, build, then [validate data accuracy, security, functionality and performance](https://learn.microsoft.com/en-us/power-bi/guidance/powerbi-migration-create-validate-content) | Your team's time |

Two things stand out. The percentages measure different things: steps automated, calculations converted, effort saved, cost cut. And the detail that would let you judge a tool is thin. Of the eight, three mention converting level-of-detail expressions (DataFactZ, Kanerika and MAQ Software), one mentions table calculations (DataFactZ) and one row-level security (Kanerika).

## Why isn't "80% automated" a number you can plan with?

Because the hard 20% is not spread evenly. [A Microsoft community blog guide](https://techcommunity.microsoft.com/blog/analyticsonazure/tableau-to-power-bi-migration-semantic-layer-first-approach-for-cloud-architects/4481009) rates calculations such as LOD expressions and window functions as the complex end of the work, and says Tableau to Power BI "is not a one-click effort." Microsoft's lessons-from-customers page admits that "[not every individual report could be faithfully replicated](https://learn.microsoft.com/en-us/power-bi/guidance/powerbi-migration-learn-from-customers)."

If a tool converts 80% of your calculated fields and the other 20% are the ones your CFO's dashboard depends on, the project is not 80% done. It is done on the easy part. A table calculation that works on whatever is in the view has no one-line twin as a DAX measure, which is the argument in [Tableau table calculations live in the view](/insights/tableau-table-calculations-live-in-the-view/).

One of the eight, Inforiver, sells visuals rather than a converter, and its own page says that "a direct, automated conversion of Tableau reports and dashboards to Power BI is generally not possible." That is the other end of the range, and it is also unquantified.

Percentages also say nothing about whether the numbers match afterward. Microsoft's validation stage asks you to match the new report's data to the legacy report, or explain the difference. Kanerika's page says "Every migrated report is validated against its Tableau original before handoff", and that is a sentence to ask every vendor for. The other pages that mention validation, testing or quality assurance do not say what gets compared with what.

## What should you ask a vendor instead?

Four questions turn a percentage into something you can compare.

1. **Percent of what, counted how?** Calculated fields, worksheets, dashboards, hours? Ask for the count from a scan of your estate, not a slide.
2. **What lands in the "unsupported" bucket?** Ask for the list by object type: LOD, table calculations, parameters, sets, row-level security, extracts.
3. **How is a converted number proven right?** A converter's output is a claim. Ask what is compared against what, on which rows, and who signs it off.
4. **Who owns the model afterward?** The same blog guide warns that copying Tableau workbooks one for one produces duplicated logic and conflicting KPIs, and recommends a central semantic model. Ask whether the output is one model or a pile of per-workbook copies.

Start with the free assessments. Two of the eight (MAQ Software and KPI Partners) offer one, and a count of your own estate is the one number in this process that is yours.

## Where does BI Migrations fit?

Not in the table. Our Tableau work is a service that starts with a free scan of your estate, and I am not claiming our tooling automates Tableau. The questions above are the ones I would put to us, too. The [Tableau to Power BI guide](/migration-guides/tableau-to-power-bi/) walks through the steps in the order a project runs them. On Domo, the vendors cannot agree that a converter exists at all, so I [laid their claims next to each other](/insights/domo-converter-claims-compared/).

An honest tool is one that tells you where it stops. The best sentence on any of these pages is "flags conversion edge cases." It is also the least quoted.

*Updated 2026-12-23: Microsoft's migration guidance does ask for a data comparison with the legacy report. Two points I had credited to that guidance come from a Microsoft Tech Community blog.*

*Updated 2026-12-28: I wrote that I had not found a comparison against the legacy report on any of the vendor pages. Kanerika's page describes one. I also had two prices as not stated when the listings show figures (DataFactZ and Pulse Convert), and left row-level security and LOD expressions out of the Kanerika row. The table and the text around it are corrected.*
