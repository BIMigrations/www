---
title: "The old dashboards keep changing while you migrate them"
heading: "Decide what happens to the <em>old</em> estate before you start."
description: "A BI migration plan describes the estate on one day, but people keep editing it. Pick a rule for those changes first, or parity testing turns into an argument."
author: amy-loomis
image: /assets/img/og/the-old-dashboards-keep-changing.png
date: 2026-12-10 07:30:00 -0500
last_modified_at: 2026-12-24 14:05:00 -0500
---

A migration plan describes your BI estate on one day. Your business does not stop on that day. Somebody in finance still needs a new column, a regional manager still asks for a filter, and an analyst still fixes a card that was showing the wrong total. All of that happens in the old platform, because that is where everyone works.

My position: the single most useful rule you can set on a migration is what happens to those changes. Not which tool, not which wave first. Decide it before the first object moves, write it down, and tell the people who make the requests.

## What goes wrong without a rule

Picture a team that inventories its estate in March and starts rebuilding in April. By June, the finance dashboard in the old tool has two new measures and a changed definition of net revenue. The rebuilt version in the new tool still has the March logic.

Nobody did anything wrong. The business asked for a change and got it, in the place it knows how to ask.

Now the parity test runs. It compares old to new and finds differences. The migration team assumes bugs and starts hunting. Two weeks later they discover the old number moved on purpose. The test was right that the numbers differ. It was wrong about why. And since you cannot tell a real defect from a legitimate change by looking at the totals, every difference needs a person to investigate. [Parity testing](/insights/parity-report-should-outlive-migration/) only works if both sides were meant to match.

The other cost is quieter. The cutover date depends on the work being finished, and the work keeps growing. It is the same scope creep as any project, except that the source of it is invisible, because the requests never touch the migration team.

## Three rules, and when each fits

You have three realistic choices. I have a favorite, but it depends on your estate.

**Freeze.** After the inventory date, nothing in the old platform changes except emergency fixes. Simple to explain, easy to enforce for a small estate, and hard to hold for longer than a few weeks. A freeze on an estate that finance relies on at month end is a freeze that breaks at the first month end. Use it for short migrations or for one wave at a time: freeze the objects in wave two while wave two is in flight.

**Ticket and log.** Changes continue, but every one goes through a ticket that also lands in a migration log. The migration team replays the log into the new build before cutover. This keeps the business moving. It also costs discipline, because the log is only as good as the habit of writing to it, and people under deadline skip habits.

**New requests go to the target.** Any new dashboard or new metric is built in the new platform and nowhere else. Existing content stays as it is until its wave. I lean toward this one for anything longer than a quarter, for a simple reason: it is the only one of the three that lets people keep building new things without adding to the pile you have to migrate. It does require that the target is usable early, for at least a pilot group, which is a reason to build a thin slice first.

Most real programs combine them: new work goes to the target, existing content in the current wave is frozen, everything else gets ticket and log. The point is not which combination. The point is that there is one, and that the person who gets the request knows it.

## Make the inventory date a real date

Everything above hangs on the inventory. If the estate is described on March 3, then March 3 is the line: before it, content is in the plan; after it, a change is a delta. Write the date on the plan.

This is where specifications help. When the estate's logic is captured as [plain files in your own repository](/open-specifications/), a later change in the old platform can be compared with what you captured, and the difference is visible text instead of a feeling. I am describing the benefit of having the snapshot in a diffable form; the habit of comparing it is yours to build.

## Retire first, argue second

Before you debate the freeze, look at how much of the estate anyone opens. Nobody asks for changes to a dashboard they never open. [Retiring that content before the migration](/insights/retire-before-you-migrate/) shrinks the freeze conversation to the objects that people care about, which are the ones whose owners will answer the phone.

It also tells you who to talk to. The people who open the content are the people who request the changes. Tell them the rule. A one-line message from the program owner, "from this date, new requests go to the new platform," does more than a clause in a project plan.

## What to write down

Four lines are enough:

1. The inventory date.
2. Which of the three rules applies to which part of the estate.
3. Who approves an exception, by name.
4. Where the log lives, if there is one.

That is the whole artifact. It will fit on a card on someone's desk. Keep it next to the [inventory itself](/insights/dashboard-count-is-the-wrong-estimate/), because the inventory is what makes the date mean something.

If you do not yet have an inventory, the [estate assessment](/services/estate-assessment/) starts with a free scan from a read-only metadata export that lists what you have. Put the date you took it at the top of the page, and check your platform's usage records for what anyone still opens.

The estate you are migrating is not a building. It is a conversation that is still going. The migration works when you decide which part of the conversation moves to the new room, and when.

The seven steps this rule sits next to are in [a BI migration approach, in the order that works](/insights/bi-migration-approach-in-order/).

*Updated 2026-12-24: corrected why I lean toward building new work in the target. A freeze also stops the old estate growing. Also removed a claim about how much of a typical estate is dormant, which I had no source for.*

*Updated 2026-12-30: an earlier version said the free estate scan reports usage. I could not confirm that, so take usage from your old platform's own records.*
