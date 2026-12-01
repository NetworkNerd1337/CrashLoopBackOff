# Maintaining This Wiki

How this wiki is built, and how to change it.

| Time | Level | You need first |
| --- | --- | --- |
| 10 minutes to read | Novice | Nothing |

## How it works

The pages live in the repository under `docs/wiki/`, and a workflow (`.github/workflows/wiki.yml`) publishes them to the GitHub wiki on every push to `main`. The wiki is a mirror — never edit pages in the wiki editor, because the next push overwrites them.

To change a page, edit the file in `docs/wiki/` and open a pull request. When it merges, the workflow syncs the change.

## First run

The wiki's git repository does not exist until the first page is created in the Wiki tab on GitHub. If the publish workflow fails at the clone step, create any first page in the Wiki tab and re-run the workflow.

## Page rules

- Every content page starts with a one-line purpose and a Time | Level | You need first table.
- Every lab page ends with a **Next:** link, forming one chain: Home → Reference Cluster → Lab 00 → … → Lab 06 → Capstone → Roadmap → Maintaining This Wiki → Home.
- Lab pages teach purpose, concepts, checkpoints, and gotchas, and link to the full lab README — they do not duplicate the full steps.
- The theme is the terminal palette (charcoal #1A1A1A, terminal green #4ADE80, bronze/amber #C9A86A, blue #38BDF8), expressed through Mermaid classDefs and shields.io badges. GitHub wikis have no custom CSS.
- No placeholders, no filler text, no attribution to any AI tool.

## The sidebar and footer

`_Sidebar.md` is the navigation shown on every page. `_Footer.md` is the line at the bottom of every page. Keep both in sync with the page list when you add or rename a page.

**Next:** [Home](Home)
