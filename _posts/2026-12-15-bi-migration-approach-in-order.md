---
title: "A BI migration approach: the decisions, in the order that works"
heading: "A BI migration is a list of decisions. <em>Order</em> matters."
description: "A practical BI migration approach in seven steps: size the estate by usage, retire first, settle where logic lives, then translate, prove parity and cut over."
author: amy-loomis
image: /assets/img/og/bi-migration-in-the-order-it-should-happen.png
date: 2026-12-15 07:30:00 -0500
last_modified_at: 2026-12-30 13:04:21 -0500
---

A BI migration approach is a sequence of seven decisions: size the estate by usage, retire what nobody opens, settle where each metric is defined, choose who will understand the result, translate, prove the numbers match, and switch the old tool off. Most of the pain I read about comes from doing those out of order.

My position: the tool you pick matters less than the order you decide things in. A good converter run before you have retired anything gives you a faster copy of a mess. Here is the order, with the reason for each step.

## 1. Size the estate by what is used and how complicated it is

Start with an inventory, but not a count. The number of dashboards mostly tells you how often the same logic was copied. What sets the effort is the calculations, the security rules and the number of distinct sources behind them. I wrote up why in [why a dashboard count gives you the wrong estimate](/insights/dashboard-count-is-the-wrong-estimate/).

You also need to know which objects anyone opens. Measure that from the old platform's own usage records instead of asking around. Our [free estate scan](/services/estate-assessment/) gives you the other half, a list of what exists, from a read-only metadata export.

## 2. Retire before you move anything

The cheapest dashboard to migrate is the one nobody opens. Take the usage evidence from step 1 and decide, object by object, what is not coming along. Ask the owners once, with a date. Silence is an answer. The full argument is in [retire before you migrate](/insights/retire-before-you-migrate/).

Do this before translation, not after. Every object you translate and then discover nobody wanted was paid for twice.

## 3. Decide where each metric is defined

Net revenue will be defined somewhere in the new estate. If the answer is "in each dashboard, again", you have rebuilt the old problem on a new platform. Pick the layer: the warehouse, a shared model, or the report. [Metric definitions belong below the dashboard](/insights/metric-definitions-live-in-the-model/) in my view, and the choice also decides what you will license and how data is stored, which [storage mode](/insights/power-bi-storage-mode-before-migrating/) makes concrete for Power BI.

This step is quick if you do it first and miserable if parity testing forces it on you in week fourteen.

## 4. Choose who will understand the result

Cost and speed decide most vendor and team choices. The better question is who will be able to explain the new estate in six months, and where that explanation is written down. [Who inherits your migration](/insights/who-inherits-the-migration/) goes through it. If your answer is "the person who did the rebuild, who has since moved on", fix that now.

## 5. Translate into something you can read

Translation is where most people think the migration is. It is the middle. Rebuilding by hand binds your analysis to the next vendor's format, and the next move starts from zero ([nobody should migrate twice](/insights/nobody-should-migrate-twice/)). Translating into [open specifications](/open-specifications/) first, then generating native objects on the target, keeps the understanding in a form your team owns. How a given source maps to a given target is covered in the [migration guides](/migration-guides/), and the route most of our readers ask about is [Domo to Power BI](/domo-to-power-bi/).

## 6. Prove the numbers match before anyone switches over

A migrated dashboard that looks right is not finished. Compare values, not screenshots, on the same filters and the same dates, and write down every difference with a reason. [Proving parity](/insights/proving-parity/) describes the method. When the report is signed off, keep it: [the parity report should outlive the migration](/insights/parity-report-should-outlive-migration/).

## 7. Cut over, then watch the old platform go quiet

Cutover is not the day the new dashboards exist. It is the day people stop using the old ones. Keep the old tool readable for a defined period and track who still logs in, so you can move them across. Set that period with the old contract in front of you, because a notice date or an end date will not wait for the logins to stop.

## How this sits next to Microsoft's own guidance

If the destination is Power BI, Microsoft publishes a [migration series](https://learn.microsoft.com/power-bi/guidance/powerbi-migration-overview) with pre-migration steps and five stages: gather requirements and prioritize, plan for deployment, conduct a proof of concept, create and validate content, and deploy, support and monitor. It is a project plan for each solution you move, and it is a good one. Its first stage prioritizes what to migrate, but retiring unused items appears among the modernization practices ("eliminating legacy items that haven't been used for some time"), not as a step of its own. My order makes it a step and puts it first, because everything after it gets cheaper.

## The step people skip

None of the steps above says what to do when the old platform keeps changing while you migrate it. It does. Someone edits a card in week six, and your parity report fills with differences that are not bugs ([more on that here](/insights/the-old-dashboards-keep-changing/)). Pick a rule for that change before step 5, and tell the people who make the requests.

The order is the whole approach. If you can only change one thing about a plan you already have, move the retire step in front of the translate step.

*Updated 2026-12-27: the list of seven decisions now matches the seven steps, and the shut-off advice now accounts for the contract's dates.*

*Updated 2026-12-30: an earlier version said the free estate scan reports usage. I could not confirm that, so take usage from your old platform's own records.*
