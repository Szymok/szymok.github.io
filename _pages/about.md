---
layout: about
title: about
permalink: /
description: "Szymon Kowalewski, Data Governance Specialist. Audyt jakości danych dla firm, test dojrzałości Data Quality oraz blog o Data Governance, Data Quality, AI i self-hostingu."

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

{% assign exp = site.data.cv | where: "title", "Doświadczenie zawodowe" | first %}
{% assign edu = site.data.cv | where: "title", "Edukacja" | first %}
{% assign certs = site.data.cv | where: "title", "Kursy i certyfikaty" | first %}

<section class="home-hero">
  <img class="home-icon" src="{{ '/assets/img/face-icon.png' | relative_url }}" alt="Szymon Kowalewski" width="105" height="135">
  <p class="home-lead">
    Audyt <span class="home-accent">jakości danych</span> dla firm: wynik w sześciu wymiarach i plan na 90 dni.<br>
    <a class="home-tag" href="/audyt-data-quality/">Zobacz ofertę audytu →</a>
  </p>
</section>

<div class="home-grid">
  <div>
    <h2 class="home-label">Doświadczenie</h2>
    <ul class="cv-list">
      {% for r in exp.contents %}
      <li><span class="cv-year">{{ r.year }}</span><span><strong>{{ r.title }}</strong><br>{{ r.institution }}
        <ul class="cv-desc">{% for d in r.description limit: 2 %}<li>{{ d }}</li>{% endfor %}</ul></span></li>
      {% endfor %}
    </ul>

    <h2 class="home-label">Edukacja</h2>
    <ul class="cv-list">
      {% for r in edu.contents %}
      <li><span class="cv-year">{{ r.year }}</span><span><strong>{{ r.title }}</strong>, {{ r.field }} ({{ r.specialization }})<br>{{ r.institution }}</span></li>
      {% endfor %}
    </ul>

  </div>

  <aside>
    <h2 class="home-label">Umiejętności</h2>
    <ul class="home-links home-skills">
      {% assign garden = '/garden/quartz/01_garden/' %}
      <li><strong>Data</strong> <a href="{{ garden }}concepts--and--fundamentals/data-governance">Data Governance</a>, <a href="{{ garden }}data-management--and--governance/quality--and--observability/jako%C5%9B%C4%87-danych">Data Quality</a>, <a href="{{ garden }}data-management--and--governance/ataccama-one/master-data-management-(mdm)">MDM</a>, <a href="{{ garden }}data-management--and--governance/ataccama-one/ataccama">Ataccama ONE</a></li>
      <li><strong>Inżynieria</strong> Python, <a href="{{ garden }}data-engineering/frameworks--and--tools/sql">SQL</a>, <a href="{{ garden }}data-engineering/frameworks--and--tools/dbt">dbt</a>, <a href="{{ garden }}data-engineering/frameworks--and--tools/snowflake">Snowflake</a>, <a href="{{ garden }}data-engineering/processing/etl-kontra-elt">ETL</a>, SAP Data Services</li>
      <li><strong>BI</strong> Qlik Sense, QlikView, Tableau, Google Analytics</li>
      <li><strong>Self-hosting i ML</strong> <a href="{{ garden }}infrastructure--and--automation/cloud--and--deployment/docker">Docker</a>, web scraping, <a href="{{ garden }}ai--and--machine-learning/general-ai/uczenie-maszynowe">ML</a>/NLP</li>
    </ul>

    <h2 class="home-label">Certyfikaty</h2>
    <ul class="home-links">
      {% assign cert_years = certs.contents | sort: "year" | reverse %}{% for y in cert_years %}{% for i in y.items %}
      <li>{{ i }} <span class="cv-year">{{ y.year }}</span></li>
      {% endfor %}{% endfor %}
    </ul>

  </aside>
</div>

<style>
  .home-hero { display: flex; align-items: center; gap: 1.5rem; margin: 1rem 0 3rem; }
  .home-icon { flex: 0 0 auto; width: 105px; height: auto; }
  html[data-theme="dark"] .home-icon { filter: invert(1); }
  .cv-desc { margin: 0.4rem 0 0; padding-left: 1.1rem; font-size: 0.85rem; list-style: disc; opacity: 0.85; }
  .cv-list .cv-desc li { display: list-item; padding: 0.1rem 0; }
  .home-skills strong { display: block; font-size: 0.75rem; letter-spacing: 0.15em; text-transform: uppercase; opacity: 0.6; }
  .home-skills li { padding: 0.4rem 0; }
  .home-lead { margin: 0; font-size: 1.6rem; font-weight: 600; line-height: 1.3; letter-spacing: -0.01em; }
  .home-accent { color: var(--global-theme-color, #1d4b8f); font-weight: 700; }
  .home-tag { display: inline-block; margin-top: 0.5rem; font-size: 0.75rem; font-weight: 700; letter-spacing: 0.25em; text-transform: uppercase; }
  .home-grid { display: grid; grid-template-columns: 1fr; gap: 2rem; }
  @media (min-width: 768px) { .home-grid { grid-template-columns: 2fr 1fr; gap: 3rem; } }
  @media (max-width: 575px) { .home-hero { flex-direction: column; text-align: center; } .cv-list li { flex-direction: column; gap: 0.15rem; } }
  .home-label { margin: 0 0 1rem; font-size: 0.75rem; font-weight: 700; letter-spacing: 0.3em; text-transform: uppercase; opacity: 0.6; }
  .cv-list, .home-links { list-style: none; padding: 0; margin: 0 0 2rem; }
  .cv-list li { display: flex; gap: 1rem; padding: 0.5rem 0; }
  .cv-year { flex: 0 0 8rem; font-size: 0.8rem; opacity: 0.7; }
  .home-links li { padding: 0.25rem 0; }
  .home-links .cv-year { margin-left: 0.4rem; }
</style>
