---
layout: about
title: about
permalink: /
description: "Szymon Kowalewski, Data Governance Specialist. Audyt jakości danych dla firm, test dojrzałości Data Quality oraz blog o Data Governance, Data Quality, AI i self-hostingu."
subtitle: <a href='/blog/'>Data Governance · Data Quality · AI · Self-hosting</a>

profile:
  align: right
  image: prof_pic.jpg
  image_circular: true # crops the image to make it circular
  more_info: >
    <p>Data Governance Specialist</p>
    <p>Trójmiasto</p>

selected_papers: false # includes a list of papers marked as "selected={true}"
social: true # includes social icons at the bottom of the page

announcements:
  enabled: false # includes a list of news items
  scrollable: true # adds a vertical scroll bar if there are more than 3 news items
  limit: 5 # leave blank to include all the news in the `_news` folder

latest_posts:
  enabled: true
  scrollable: true # adds a vertical scroll bar if there are more than 3 new posts items
  limit: 3 # leave blank to include all the blog posts
---

<div class="home-hero">
  <p class="home-lead">Audyt jakości danych dla firm: wynik w sześciu wymiarach i plan na 90 dni.</p>
  <p>Mierzę, jak bardzo dane w Twojej firmie są zepsute, wskazuję, co naprawić najpierw, i zostawiam plan działania. Stała cena, bez kupowania licencji.</p>
  <p class="home-actions">
    <a class="home-btn" href="/audyt-data-quality/">Zobacz ofertę audytu</a>  </p>
</div>

{% assign exp = site.data.cv | where: "title", "Doświadczenie zawodowe" | first %}
{% assign edu = site.data.cv | where: "title", "Edukacja" | first %}

## Doświadczenie

<ul class="cv-list">
  {% for r in exp.contents %}
  <li><span class="cv-year">{{ r.year }}</span><strong>{{ r.title }}</strong>, {{ r.institution }}</li>
  {% endfor %}
</ul>

## Edukacja

<ul class="cv-list">
  {% for r in edu.contents %}
  <li><span class="cv-year">{{ r.year }}</span><strong>{{ r.title }}</strong>, {{ r.institution }}</li>
  {% endfor %}
</ul>

## Linki

[Blog](/blog/) · [Ogród wiedzy](/garden/) · [Narzędzia](/narzedzia/)

<style>
  .home-hero { margin: 0 0 1.5rem; padding: 1.25rem 1.5rem; border: 1px solid color-mix(in srgb, currentColor 18%, transparent); border-left: 6px solid var(--global-theme-color, #1d4b8f); border-radius: 8px; }
  .home-lead { margin: 0 0 0.5rem; font-size: 1.35rem; font-weight: 700; line-height: 1.25; }
  .home-actions { display: flex; flex-wrap: wrap; gap: 0.75rem; margin: 1rem 0 0; }
  .home-btn { display: inline-block; padding: 0.55rem 1.1rem; border: 2px solid var(--global-theme-color, #1d4b8f); border-radius: 6px; background: var(--global-theme-color, #1d4b8f); color: #fff; font-weight: 600; text-decoration: none; }
  .home-btn:hover, .home-btn:focus-visible { filter: brightness(1.12); color: #fff; text-decoration: none; }
  html[data-theme="dark"] .home-btn:not(.home-btn-ghost), html[data-theme="dark"] .home-btn:not(.home-btn-ghost):hover { color: #1c1c1d; }
  .home-btn-ghost { background: transparent; color: var(--global-theme-color, #1d4b8f); }
  .home-btn-ghost:hover, .home-btn-ghost:focus-visible { color: var(--global-theme-color, #1d4b8f); background: color-mix(in srgb, var(--global-theme-color, #1d4b8f) 10%, transparent); }
  .cv-list { list-style: none; padding: 0; margin: 0 0 1.5rem; }
  .cv-list li { display: flex; gap: 1rem; padding: 0.35rem 0; }
  .cv-year { flex: 0 0 9rem; font-size: 0.85rem; opacity: 0.7; }
</style>
