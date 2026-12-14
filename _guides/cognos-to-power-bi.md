---
title: Cognos to Power BI migration guide
crumb: Cognos to Power BI
heading: "Cognos to Power BI, <em>mapped.</em>"
description: How Cognos Framework Manager packages, determinants, security filters and reports map onto Power BI semantic models, row-level security and paginated reports.
from: Cognos
to: Power BI
order: 5
faqs:
  - q: What does a Cognos Framework Manager package become in Power BI?
    a: "A package is the published subset of a Framework Manager project, so the closest Power BI object is a semantic model. The tables come from the package's query subjects, which usually means views in the warehouse rather than logic recreated in the model. A package that served many audiences may become several smaller semantic models."
  - q: How do Cognos data security filters map to Power BI row-level security?
    a: "A Framework Manager security filter is applied to a query subject for a set of users, groups or roles. In Power BI it becomes a role whose DAX expression returns true or false per row. Both systems add up the roles a person belongs to, but IBM also ANDs a role with the role it is based on, and that inheritance has to be rebuilt by hand. Microsoft documents that RLS applies only to workspace Viewers."
  - q: What replaces Cognos bursting in Power BI?
    a: "Nothing is identical. A burst splits one run by a key, and the split is the access rule. Power BI's dynamic per recipient subscriptions send a view to a list of recipients, and Microsoft states that receiving the email does not guarantee access to the report. Inventory the bursts, then rebuild the access rule as row-level security first and the delivery second."
  - q: Do Cognos reports become Power BI reports or paginated reports?
    a: "Both, depending on the report. Microsoft describes paginated reports as optimized for printing or PDF generation and Power BI reports as optimized for exploration and interactivity. A fixed-layout invoice or statement belongs with the first. A report people click through to find a pattern belongs with the second."
  - q: What happens to Cognos parameter maps and macros?
    a: "Power BI has no object for them. A parameter map is a key-value lookup that Framework Manager resolves while it builds the query, so each one is replaced by a lookup table in the warehouse or by explicit logic in the model. Read each macro before deleting it, since a parameter map can carry a security rule or a language rule."
---

Cognos and Power BI split the work differently. In Cognos, a modeler builds a project in Framework Manager, publishes a package, and report authors build on the package. Security, join rules and even the language of the labels are decided in that model, before anyone opens a report. In Power BI the semantic model is the same idea, with fewer places to hide logic.

This guide covers Framework Manager packages and the reports built on them. Data modules, the browser-based modeling tool, deserve their own pass and are not mapped here.

## Concept *mapping*

| Cognos | Power BI | Notes |
|---|---|---|
| Framework Manager project | Semantic model, plus the warehouse views under it | The project holds the business rules; decide what moves down into SQL. |
| Namespace | Folders and naming in the model | IBM uses namespaces to keep objects from different databases apart. |
| Package | Semantic model | IBM defines a package as the published subset of a project. |
| Data source query subject | Table | One per imported table or view. |
| Model query subject | View in the warehouse, or a table in the model | Built on other query subjects, so its logic needs reading. |
| Stored procedure query subject | Warehouse table or view, loaded by a pipeline | IBM supports only user-defined stored procedures here. |
| Determinant | Grain of the table, set by its key and relationships | No object to port. The grain has to be right in the star schema. |
| Query item | Column or measure | IBM's Usage property (identifier, fact, attribute) tells you which. |
| Relationship | Relationship | Check cardinality and filter direction. |
| Parameter map, session parameter, macro | Lookup table or explicit logic | Resolved before the model is built. |
| Security filter | Row-level security role | Tested role by role. |
| Burst report | Row-level security plus a dynamic subscription | Not equivalent. See below. |
| Report with fixed page layout | Paginated report | Microsoft's term for print-ready output. |
| Exploratory report or dashboard | Power BI report | Rebuilt, not converted. |

## Where to take *care*

### Determinants

IBM says determinants "reflect granularity by representing subsets or groups of data in a query subject and are used to ensure correct aggregation of this repeated data." They are imported from the keys and indexes in the database, and IBM recommends reviewing and changing them. That means a Cognos model can carry hand-edited grain rules that exist nowhere else. Power BI has no such object. The same correctness comes from a dimension table with a unique key and a fact table at a known grain, so list each edited determinant and check that the target model produces the same totals.

### Security filters

IBM's guide says that if a user has multiple roles, the security filters belonging to these roles "are joined together with ORs". If a role is based on another role, the filters are joined with ANDs. Power BI roles are additive too, so the first rule carries over. The second does not, and a role built on another role is where access quietly widens after a move.

Where the filter depends on values in the database, IBM points to a parameter map that maps those values to roles and groups, read through a macro. The Power BI shape is dynamic row-level security: a mapping table in the model and a filter such as `[UserEmail] = USERPRINCIPALNAME()`. Cognos groups often come from a directory. Power BI accepts Microsoft Entra security groups, distribution groups and mail-enabled groups in roles, and Microsoft says Microsoft 365 groups are not supported.

Microsoft documents that RLS applies only to workspace Viewers, not to Admin, Member or Contributor. Whoever builds the migration will see everything unless they test as a role. A parity test for security is a table: one real user per role, the row count each sees in Cognos, the row count each sees in Power BI. They match or the cutover waits.

### Bursting

IBM describes bursting as running a report once and dividing the results so each recipient sees a subset of the data. The burst key is the access rule. Power BI's dynamic per recipient subscriptions need a workspace on Premium or Fabric capacity, read recipients from a semantic model capped at 1,000 rows, and send a view without granting access to the report. Rebuild the rule as row-level security, then rebuild the delivery.

### Language and macros

Framework Manager can serve labels in the user's language through a parameter map and the run locale. Before rebuilding that, find out whether anyone still opens the report in the second language.

### Fixed layouts

Microsoft's guidance says to consider a paginated report when a report must be printed or output as PDF, or when a table could expand past the page. Reports outside those cases can usually be rebuilt as normal Power BI reports. Sort the report inventory into those two piles before estimating any effort.

## A migration *checklist*

1. Inventory packages, reports, bursts and schedules; retire what nobody ran this year.
2. List every security filter, with the groups and roles it names, and every role based on another role.
3. Move model query subjects down into warehouse views where they carry business logic.
4. Review each edited determinant and confirm the grain of the target tables.
5. Build semantic models from the packages that survive the inventory.
6. Rebuild reports, sorted into paginated and interactive.
7. Rebuild row-level security, then delivery, and parity-test both with real users.
8. Run both platforms in parallel, sign off each wave, then switch off Cognos.

## Cognos to Power BI *FAQs*

{% include faq.html items=page.faqs %}

Sources: IBM, Cognos Framework Manager 11.2.0 User Guide (project objects, determinants, security, parameter maps); IBM Cognos Analytics documentation on bursting reports; Microsoft Learn pages on row-level security, paginated reports and dynamic subscriptions, read December 2026. I did not run a Cognos or Power BI instance for this guide.

See also: [Platforms](/platforms/) · [Power BI](/platforms/power-bi/) · [Risk & governance](/risk-governance/)
