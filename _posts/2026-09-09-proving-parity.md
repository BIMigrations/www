---
title: "Proving parity after a BI migration"
heading: "Proving <em>parity.</em>"
description: A migrated dashboard that looks right isn't finished. Here's how automated parity tests show the numbers really match before anyone cuts over.
author: amy-loomis
image: /assets/img/og/proving-parity.png
last_modified_at: 2026-12-28 11:36:01 -0500
---

The fastest way to lose trust in a new BI platform is for someone to spot a number that doesn't match the old one. After that, every figure is doubted, and people keep the old dashboards open "just to check". Parity testing exists to make sure that moment never happens.

## Looking right isn't *enough*

A rebuilt dashboard can look identical and still be wrong. Common causes:

- A calculation evaluated in a different context: per row instead of per group, or across tables at different grains ([Looker uses symmetric aggregates](https://docs.cloud.google.com/looker/docs/reference/param-explore-symmetric-aggregates) to keep a correctly declared join from inflating a sum, while in Power BI a total held on the parent table ignores a filter on a child table unless you design for it, see [what symmetric aggregates did](/insights/looker-symmetric-aggregates/)). Tableau LOD expressions rewritten in DAX are a classic case (see [Tableau to Power BI migration](/tableau-to-power-bi/) and [FIXED is not ALLEXCEPT](/insights/tableau-fixed-is-not-allexcept/)), as are Domo Beast Modes (see [FIXED functions in Beast Modes](/insights/beast-mode-fixed-to-dax/) and [Domo to Power BI migration](/domo-to-power-bi/)). Qlik set expressions under a chart axis are another (see [Qlik's {1} ignores selections, not the axis](/insights/qlik-set-analysis-identifier/)).
- A filter applied at a different stage.
- Capital letters. [Power BI's engine treats `Closed` and `CLOSED` as the same value](https://learn.microsoft.com/en-us/power-bi/transform-model/desktop-data-types), so a filter or a group can take in rows the old platform kept apart while the unfiltered total still matches.
- [Nulls](/insights/domo-null-is-not-power-bi-blank/), rounding or time zones handled differently.
- Row-level security that's slightly more or less permissive than before.

None of these show up in a visual check of one screen with one set of filters.

## What a parity test *does*

For each migrated metric, a parity test asks the source and the target the same question, across the same slices, and compares the answers:

1. **Choose the slices** the dashboards actually use, by period, region, product and so on.
2. **Query both platforms** for the metric at each slice, with both holding the same data load.
3. **Compare** the results within an agreed tolerance: exact for counts and currency, explicit for anything else.
4. **Report** every result, and block cutover for anything that fails.

Because the tests are automated, they can be run after every change, not just once before go-live.

## Test the *permissions* too

Parity isn't only about values. [For each security role, check](https://learn.microsoft.com/en-us/fabric/security/service-admin-row-level-security) that a user in that role sees the same rows on both platforms. A migration that shows the right numbers to the wrong people isn't a success. The storage mode you pick changes how that security behaves, which is why [it is worth settling before the build](/insights/power-bi-storage-mode-before-migrating/).

## Make it part of *sign-off*

Parity reports work best as the basis for business sign-off. Instead of "does this look right to you?", owners are asked to approve a report showing every metric that was tested, at which slices, and with what result. That's a much easier conversation, and a much more defensible one.

Parity testing is built into every [full migration](/services/full-migration/). Read more about [risk and governance](/risk-governance/). If you are comparing vendors, [here is a checklist for testing a Domo migration](/insights/test-an-automated-domo-migration/) before you commit.

And once the old platform is switched off, the signed-off numbers need a home too: [the parity report should outlive the migration](/insights/parity-report-should-outlive-migration/).

Parity is step six of [a BI migration approach, in the order that works](/insights/bi-migration-approach-in-order/).

*Updated 2026-12-27: added that both platforms need the same data load before their numbers are compared, and that Power BI ignores capitals in text.*
