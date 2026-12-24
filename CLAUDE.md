# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

@AGENTS.md

`AGENTS.md` (with `.github/copilot-instructions.md` and `docs/BOUNDARIES.md`) covers ownership boundaries and the command set. This file says what this particular site is and how to check a change.

## What this site is

The personal site and blog of a data governance / data quality practitioner, live at <https://skszymon.eu> (served from the root: `url` is set, `baseurl` is empty). It is built on the `al-folio` v1.x thin starter: runtime, layouts and Sass come from versioned gems pinned in `Gemfile`.

- Content is in Polish (`lang: pl`): `_posts`, `_pages`, and `_dq_tools` (one page per vendor tool at `/narzedzia/<name>/`, posts filtered by tag).
- SQL shown in a post ships as a runnable file in `assets/files/*.sql`. Verify it against PostgreSQL 16 before publishing.
- Posts appear on their date (`future: false`); `deploy.yml` rebuilds daily, so a future-dated post goes live without a push.
- `/garden/` is a separate Quartz site from another repo, added only by `deploy.yml`. Local builds and the link checker do not have it.
- `assets/tools/dq-profiler/` is a self-hosted, byte-exact build (SHA-256 sums in its `VERSION`). Never reformat or hand-edit it; `test/integration_profiler.sh` guards it.

## How to check a change

Run only what matches the change, once:

| Change                                   | Check                                                           |
| ---------------------------------------- | --------------------------------------------------------------- |
| Post or page text                        | `npm run lint:prettier`, then a site build                      |
| SQL in a post                            | the above, plus run the `.sql` file on PostgreSQL 16            |
| Layout, include, Sass, navigation        | the above, plus `npm run test:visual` and a look at both themes |
| `_config.yml`, `Gemfile`, gem override   | `npm run lint:style-contract`, a site build, the override audit |
| DQ Profiler files or pages linking to it | `bash test/integration_profiler.sh`                             |

This Windows machine has no local Ruby, so build in Docker (PowerShell):

```powershell
docker run --rm -v "${PWD}:/srv/jekyll" -w /srv/jekyll --entrypoint bash amirpourmand/al-folio:latest -c "bundle install && bundle exec jekyll build -d /tmp/_site"
```

For the override audit, replace the build command with `bundle exec al-folio upgrade overrides audit`. For a preview, `docker compose up -d` serves <http://127.0.0.1:8080/>. It builds into the container's `/tmp/_site` (writing `_site` through the bind mount deadlocked) and restarts when `_config.yml` changes.

## Before changing runtime behaviour

- Layout, include, tag, filter and feature behaviour belongs to the gems (`al_folio_core` is the theme and the hub; `docs/BOUNDARIES.md` maps the rest).
- The site does keep a few local overrides in `_includes/` and `_sass/`. Each one must be listed in `.al-folio-overrides.yml`, or the style contract fails. After bumping a gem, run the override audit, port upstream changes for anything `stale`, then `bundle exec al-folio upgrade overrides accept <path>` and commit the file.
- `Gemfile` pins and the `plugins:` list in `_config.yml` must stay in sync.
- Features are gated twice (site flag and page front matter) and fail silently: a missing gem or flag renders nothing.
- Keep the `al_folio:` config contract keys and the `third_party_libraries` SRI pins.
- Prettier uses `printWidth: 150` with the Liquid plugin.
