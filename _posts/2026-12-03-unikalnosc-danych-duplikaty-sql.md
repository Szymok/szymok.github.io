---
layout: post
title: "Unikalność danych: jak wykryć duplikaty w SQL"
date: 2026-12-03 08:00:00
description: "Jak mierzyć unikalność danych i wykrywać duplikaty w SQL: GROUP BY, ROW_NUMBER, normalizacja tekstu i pg_trgm. Przykłady z danych piłkarskich, zapytania z wynikami i pułapki."
tags: [data-quality, unikalnosc-danych, duplikaty, sql, postgresql, pg-trgm]
categories: [data-governance]
giscus_comments: true
toc:
  sidebar: left
---

Zwykłe `UNIQUE` na kolumnie nie wystarczy, żeby dane były unikalne. Ten sam piłkarz może wejść do tabeli czterokrotnie: z ponowionego ładowania, z innego źródła, z nadmiarową spacją i z literówką w nazwisku. Poniżej pokazuję, jak **wykrywać duplikaty w SQL** (PostgreSQL), jak liczyć **wskaźnik unikalności** i gdzie automatyczne łączenie rekordów niszczy poprawne dane. To trzeci wpis serii po [kompletności](/blog/2026/kompletnosc-danych-sql/) i [regułach jakości danych](/blog/2026/reguly-jakosci-danych-sql/).

Dane są syntetyczne, ale piłkarskie: zawodnicy, kluby i mecze z kilku źródeł to dobre pole do testowania duplikatów, bo te same osoby i drużyny naprawdę występują tam pod różnymi zapisami. Dokładnie z tym problemem mierzy się [football-dq](https://git.skszymon.eu/football-dq), mój projekt do porównywania danych piłkarskich z kilku publicznych źródeł. Tabelę i trzy zapytania pobierzesz jako [unikalnosc-danych.sql](/assets/files/unikalnosc-danych.sql). Uruchomiłem je w PostgreSQL 16, a wyniki poniżej są prosto z tego uruchomienia. Na razie linkuję samo repozytorium, bo publicznego dema jeszcze nie ma.

## Co znaczy „unikalne”

Unikalność z [wpisu o wymiarach](/blog/2026/data-quality-dimensions/) to pytanie, czy ta sama rzecz jest zapisana tylko raz. Kłopot w tym, że „ta sama rzecz” nie jest tym samym co „ta sama wartość w kolumnie”. W praktyce spotkasz trzy różne problemy:

- **Ten sam klucz, ten sam obiekt**: duplikat dokładny, zwykle skutek ponowionego ładowania pliku lub zapytania do API.
- **Różne klucze, ten sam obiekt**: duplikat rozmyty. Ten sam zawodnik ma inny identyfikator w każdym źródle i inaczej zapisane nazwisko.
- **Ten sam klucz lub nazwa, różne obiekty**: fałszywy duplikat. Dwóch różnych piłkarzy o tym samym nazwisku.

Pierwszy typ łapie `GROUP BY`. Drugi wymaga normalizacji i dopasowania rozmytego. Trzeci to błąd, który popełnia **narzędzie**, a nie dane, gdy łączy rekordy zbyt chętnie.

Jeszcze jedno ostrzeżenie: sam klucz zastępczy (`SERIAL`, `IDENTITY`) nie chroni przed duplikatami. Każdy wstawiony wiersz dostaje nowy numer, więc tabela bez błędu przyjmie tego samego zawodnika dziesięć razy.

## Dane testowe

Tabela `stg_players` ma 10 wierszy, a w nich 6 prawdziwych piłkarzy. Błędy są celowe:

- `row_id = 1, 2`: ten sam rekord załadowany dwa razy (ten sam `external_id`).
- `row_id = 3`: ten sam zawodnik z innego źródła, z podwójną spacją i spacją na końcu.
- `row_id = 4`: literówka `Lewandowsky`, bez identyfikatora.
- `row_id = 5, 6`: `Piotr Zieliński` i `piotr zielinski` z różnych źródeł.
- `row_id = 7, 8`: dwóch różnych piłkarzy o nazwisku Luis Suárez (ur. 1987 i 1997). To **nie** jest duplikat.
- `row_id = 9, 10`: Moussa Dembélé (Francuz, ur. 1996) i Mousa Dembélé (Belg, ur. 1987). Też **nie** duplikat.

Przed zapytaniami potrzebujesz trzech rozszerzeń: `unaccent`, `pg_trgm` i `fuzzystrmatch`. Wszystkie są w standardowej paczce `contrib`.

## U1: duplikaty klucza i wskaźnik unikalności

Najprostszy test: grupuj po kluczu źródłowym i policz grupy większe niż 1. Wiersze z `NULL` w kluczu odsiewam, bo `GROUP BY` skleja wszystkie `NULL` w jedną grupę i zgłosiłby fałszywy duplikat.

```sql
-- U1: duplikaty klucza źródłowego i dwa wskaźniki unikalności
WITH key_groups AS (
    SELECT source_system, external_id, COUNT(*) AS row_cnt
    FROM stg_players
    WHERE external_id IS NOT NULL
    GROUP BY source_system, external_id
)
SELECT
    SUM(row_cnt)                                             AS total_checked_rows,
    COUNT(*)                                                 AS distinct_keys,
    COUNT(*) FILTER (WHERE row_cnt = 1)                      AS singleton_rows,
    COUNT(*) FILTER (WHERE row_cnt > 1)                      AS duplicated_keys,
    COALESCE(SUM(row_cnt - 1) FILTER (WHERE row_cnt > 1), 0) AS excess_duplicate_rows,
    ROUND(100.0 * COUNT(*) / NULLIF(SUM(row_cnt), 0), 2)     AS uniqueness_distinct_pct,
    ROUND(100.0 * COUNT(*) FILTER (WHERE row_cnt = 1)
          / NULLIF(SUM(row_cnt), 0), 2)                      AS uniqueness_singleton_pct
FROM key_groups;
```

**Wynik:** sprawdzonych 8 wierszy (dwa z `NULL` pominięte), 7 różnych kluczy, 1 zduplikowany klucz, 1 nadmiarowy wiersz.

Wskaźnik unikalności można policzyć na dwa sposoby i dają różne liczby:

- **Różne wartości do wszystkich**: `COUNT(DISTINCT klucz) / COUNT(*)`. Tutaj **87,5%** (7/8).
- **Rekordy pojedyncze do wszystkich**: wiersze, które nie mają żadnego sobowtóra, podzielone przez wszystkie. Tutaj **75,0%** (6/8), bo oba wiersze zduplikowanego klucza liczą się jako błędne.

Wybierz jedną definicję i trzymaj się jej w całym scorecardzie. Raportuj też liczbę nadmiarowych rekordów, bo 99,9% unikalności w tabeli z milionem zdarzeń meczowych to nadal tysiąc zdublowanych akcji.

I jedna lekcja z tego zapytania: **wysoki wynik 87,5% maskuje fakt, że klucz techniczny wyłapał tylko jeden z czterech nadmiarowych rekordów.** Reszta duplikatów ma inny klucz albo wcale go nie ma.

## U2: normalizacja i ROW_NUMBER

Żeby zobaczyć duplikaty między źródłami, porównujemy znormalizowane nazwisko razem z datą urodzenia. Normalizacja to cztery kroki: `normalize` (jednolita forma znaków Unicode), `unaccent` (bez diakrytyków), `lower` i `btrim` z `regexp_replace` na wielokrotne spacje. Samo `TRIM()` nie ruszy podwójnej spacji w środku napisu.

```sql
-- U2: normalizacja tekstu + ROW_NUMBER() do wskazywania duplikatów
WITH normalized AS (
    SELECT
        row_id, source_system, full_name,
        regexp_replace(btrim(lower(unaccent(normalize(full_name, NFC)))), '\s+', ' ', 'g') AS norm_name,
        birth_date, loaded_at
    FROM stg_players
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (PARTITION BY norm_name, birth_date ORDER BY loaded_at DESC, row_id DESC) AS rn,
        COUNT(*)     OVER (PARTITION BY norm_name, birth_date) AS grp_cnt
    FROM normalized
)
SELECT row_id, source_system, full_name, norm_name, birth_date, rn, grp_cnt
FROM ranked
WHERE grp_cnt > 1
ORDER BY norm_name, rn;
```

**Wynik: 5 wierszy w dwóch grupach.**

| `row_id` | źródło        | `norm_name`          | `rn` | `grp_cnt` |
| -------- | ------------- | -------------------- | ---- | --------- |
| 6        | transfermarkt | `piotr zielinski`    | 1    | 2         |
| 5        | fbref         | `piotr zielinski`    | 2    | 2         |
| 3        | transfermarkt | `robert lewandowski` | 1    | 3         |
| 2        | fbref         | `robert lewandowski` | 2    | 3         |
| 1        | fbref         | `robert lewandowski` | 3    | 3         |

Po normalizacji mamy 7 grup na 10 wierszy, czyli **70%**. Obaj Suárezowie zostali rozdzieleni, bo w `PARTITION BY` jest data urodzenia.

Trzy rzeczy, które ten wynik pokazuje:

- **`ROW_NUMBER()`, nie `RANK()`.** `RANK()` przy remisie w `ORDER BY` nadaje tę samą rangę, więc przy usuwaniu duplikat może przeżyć albo zniknąć oba wiersze. `ROW_NUMBER()` zawsze numeruje jednoznacznie, o ile dodasz tie-breaker (`row_id` na końcu `ORDER BY`).
- **„Najnowszy wygrywa” nie znaczy „najlepszy”.** Zwycięzcą (`rn = 1`) jest `row_id = 3` z brudnymi spacjami, a nie czysty `row_id = 2`. Reguła przetrwania powinna brać pod uwagę jakość rekordu albo priorytet źródła, nie samą datę ładowania.
- **Literówka dalej siedzi.** `Robert Lewandowsky` (`row_id = 4`) nie wpadł do żadnej grupy. To zadanie dla trzeciego zapytania.

Do usunięcia nadmiarowych wierszy w PostgreSQL użyj `DELETE ... USING ranked r WHERE s.row_id = r.row_id AND r.rn > 1` z `RETURNING`, najlepiej w transakcji i po sprawdzeniu, czy do wierszy nie odwołują się inne tabele. Nie usuwaj w ciemno: duplikat z powiązaniami trzeba najpierw scalić, a dopiero potem skasować.

## U3: dopasowanie rozmyte i pułapka podobnych nazwisk

Moduł `pg_trgm` rozbija tekst na trójki znaków, a `similarity()` zwraca iloraz części wspólnej do sumy, od 0 do 1. `levenshtein()` z `fuzzystrmatch` liczy minimalną liczbę zmian pojedynczych znaków. Poniższe zapytanie porównuje wszystkie pary „reprezentantów” grup i wyświetla te o podobieństwie od 0,45.

```sql
-- U3: dopasowanie rozmyte (pg_trgm + levenshtein) i rola kontekstu
WITH normalized AS (
    SELECT
        row_id, full_name,
        regexp_replace(btrim(lower(unaccent(normalize(full_name, NFC)))), '\s+', ' ', 'g') AS norm_name,
        birth_date, loaded_at
    FROM stg_players
),
reps AS (
    SELECT DISTINCT ON (norm_name, birth_date) row_id, full_name, norm_name, birth_date
    FROM normalized
    ORDER BY norm_name, birth_date, loaded_at DESC, row_id DESC
)
SELECT
    p1.row_id AS id_1, p1.full_name AS name_1, p1.birth_date AS dob_1,
    p2.row_id AS id_2, p2.full_name AS name_2, p2.birth_date AS dob_2,
    ROUND(similarity(p1.norm_name, p2.norm_name)::numeric, 4) AS trgm_sim,
    levenshtein(p1.norm_name, p2.norm_name)                   AS lev_dist,
    (p1.birth_date = p2.birth_date)                           AS same_birth_date
FROM reps p1
JOIN reps p2
  ON p1.row_id < p2.row_id
 AND similarity(p1.norm_name, p2.norm_name) >= 0.45
ORDER BY same_birth_date DESC, trgm_sim DESC;
```

**Wynik: 3 pary.**

| Para                                    | `trgm_sim` | `lev_dist` | ta sama data urodzenia | werdykt              |
| --------------------------------------- | ---------- | ---------- | ---------------------- | -------------------- |
| Lewandowski / Lewandowsky               | 0,8095     | 1          | tak                    | kandydat do scalenia |
| Moussa Dembélé / Mousa Dembélé          | **0,8125** | 1          | nie                    | **inny zawodnik**    |
| Luis Suárez (1987) / Luis Suárez (1997) | 1,0000     | 0          | nie                    | **inny zawodnik**    |

Tabela pokazuje sedno problemu: **dwóch różnych piłkarzy dostało wyższe podobieństwo (0,8125) niż prawdziwa literówka u jednego (0,8095).** Próg tekstowy sam nie odróżni błędu zapisu od dwóch ludzi. Obaj Suárezowie mają podobieństwo równe 1, bo imię i nazwisko są identyczne. Rozstrzyga dopiero kontekst: data urodzenia, a w razie braku roku narodowość lub klub.

Co z tego wynika w praktyce:

- **Domyślny próg operatora `%` to 0,3** i jest ustawiony pod wyszukiwarkę tolerującą literówki, a nie pod deduplikację. Dla znormalizowanych nazwisk zacznij od 0,55-0,70 i dołóż warunek kontekstowy. Zmieniaj go przez `SET LOCAL pg_trgm.similarity_threshold`, żeby nie wpłynąć na inne sesje.
- **Zapis z inicjałem** (`r. lewandowski`) ma `similarity` 0,65, ale `word_similarity` 0,86. Przy skróconych imionach druga funkcja jest lepszym wyborem.
- **Skróty klubów** nie nadają się do dopasowania rozmytego: `man utd` kontra `manchester united` to zaledwie 0,18, a `bmg` kontra `borussia monchengladbach` 0,04. Tu potrzebna jest zwykła tabela aliasów, a fuzzy co najwyżej podpowie kandydata do ręcznego wpisu.
- **Fonetyka nie pomaga tam, gdzie się spodziewasz.** `soundex` daje to samo `L532` dla `Lewandowski`, `Lewandowsky` i `Lewandowicz`, czyli łączy też nazwisko, którego nie chcesz łączyć. Dokumentacja PostgreSQL ostrzega zresztą, że `soundex` słabo radzi sobie z UTF-8 i nazwami nieangielskimi.

### Wydajność: blokowanie

Porównanie każdego z każdym to n(n-1)/2 par, czyli dla 100 000 wierszy prawie 5 miliardów porównań. Dlatego w prawdziwej tabeli przenosisz warunek kontekstowy do `JOIN` (**blokowanie**) i porównujesz rozmyte tylko wewnątrz bloku, na przykład po dacie urodzenia albo po roku urodzenia i pierwszej literze nazwiska.

Dwie uwagi o indeksach. Po pierwsze, indeks trigramowy (GIN lub GiST) przyspiesza operator `%`, ale **warunek `similarity(a, b) > 0.5` go omija**. Po drugie, `unaccent()` jest oznaczona jako `STABLE`, więc nie zbudujesz indeksu bezpośrednio na `unaccent(kolumna)`. Trzeba opakować ją własną funkcją `IMMUTABLE` i pamiętać o `REINDEX` po zmianie słownika.

## Kiedy duplikat nie jest błędem

Zanim uznasz powtórzony klucz za defekt, sprawdź, na jakim poziomie szczegółowości jest tabela:

- **Imiennicy.** Dwóch Luisów Suárezów i dwóch Dembélé to osobni zawodnicy. Klucz musi zawierać datę urodzenia albo identyfikator.
- **Powroty do klubu.** Jadon Sancho przeszedł do Manchesteru United, a w styczniu 2024 wrócił na wypożyczenie do Borussii Dortmund. Para `(zawodnik, klub)` w tabeli transferów może się więc legalnie powtórzyć, o ile klucz obejmuje datę transferu.
- **Mecze tych samych drużyn.** Liga u siebie i na wyjeździe, dwumecze, powtórki. `(gospodarz, gość, sezon)` nie identyfikuje meczu.
- **Historia zmian (SCD Type 2).** W wymiarze z historią ten sam klucz naturalny występuje w każdej wersji. Unikalność sprawdzasz wtedy na parze `(klucz, data_od)` albo tylko na wierszach aktualnych.

## Od wykrywania do zapobiegania

Wykrywanie to reakcja, a zapobieganie to tańsza część. W PostgreSQL masz cztery narzędzia:

- `PRIMARY KEY` i `UNIQUE` na kluczu naturalnym, bo klucz zastępczy tego nie załatwi.
- `UNIQUE NULLS NOT DISTINCT` (od PostgreSQL 15). Domyślnie `UNIQUE` dopuszcza wiele `NULL`, więc kolumna z samymi pustymi wartościami przejdzie bez błędu.
- Unikalny indeks na wyrażeniu, na przykład `CREATE UNIQUE INDEX ... ON klub (lower(btrim(nazwa)))`, żeby wielkość liter i spacje nie omijały ograniczenia.
- Unikalny indeks częściowy z `WHERE`, na przykład tylko dla rekordów aktualnych.

Praktyczny układ warstw: w warstwie surowej (staging) nie dawaj twardych ograniczeń, żeby jeden duplikat nie zatrzymał całego ładowania, tylko mierz unikalność jak w U1-U2. Duplikaty dokładne usuwaj automatycznie, a pary z fuzzy kieruj do **kolejki przeglądu**, gdzie człowiek zatwierdza łączenie. W warstwie docelowej wymuszaj unikalność ograniczeniami i trzymaj osobną tabelę mapowania `(źródło, identyfikator_zewnętrzny)` na jeden klucz kanoniczny. Tak powstaje złoty rekord.

W narzędziach do jakości danych ta sama reguła wygląda inaczej, ale mierzy to samo. W dbt jest gotowy test `unique`, który **pomija wartości `NULL`**, więc trzeba go sparować z `not_null`. Great Expectations ma `ExpectColumnValuesToBeUnique` i wersję dla kilku kolumn naraz. W Sodzie reguła to `duplicate_count(kolumna) = 0`.

## Różnice między bazami

Składnia `GROUP BY ... HAVING COUNT(*) > 1` jest wszędzie taka sama, ale wynik zależy od porównywania tekstu:

- **PostgreSQL** domyślnie rozróżnia wielkość liter i znaki diakrytyczne, więc bez `lower()` i `unaccent()` przeoczysz `Inter` i `inter`.
- **SQL Server** zwykle ma kolację niewrażliwą na wielkość liter (`_CI_`), a akcenty ignoruje dopiero wariant `_CI_AI`. Nie ma `unaccent()`. `UNIQUE` dopuszcza tylko jeden `NULL`.
- **MySQL 8** z kolacją `utf8mb4_0900_ai_ci` ignoruje wielkość liter i akcenty. Usuwanie z `ROW_NUMBER()` wymaga `DELETE ... JOIN`, bo podzapytanie do tej samej tabeli zwraca błąd 1093.

## Czego te zapytania nie rozstrzygną

- **Nie wiedzą, kto jest kim.** Dopasowanie rozmyte daje kandydatów. Decyzję o scaleniu, zwłaszcza dwóch rekordów z historią, podejmuje człowiek albo reguła zatwierdzona przez właściciela danych.
- **Próg to decyzja biznesowa.** Że 0,65 to „kandydat”, a 0,9 „prawie na pewno”, ustala właściciel danych. W tym wpisie to punkt wyjścia, nie norma.
- **Wynik 100% unikalności nie znaczy, że dane są dobre.** Tabela może być w pełni unikalna i jednocześnie niedokładna albo niespójna. To osobne wymiary.

## Co dalej

- Reguła unikalności (wskaźnik w staging, kolejka kandydatów po blokowaniu, walidacja warstwy docelowej) to ten sam problem, który rozwiązuje [football-dq](https://git.skszymon.eu/football-dq). Projekt łączy mecze z kilku źródeł po parze drużyn i liczy duplikaty meczów względem odniesienia. Brakuje mu jeszcze dopasowania zawodników, czyli dokładnie zadania z zapytania U3. Projekt jest też na liście [narzędzi](/narzedzia/).
- Dopisz wynik do [arkusza Scorecard](/scorecard/) i ustaw własny próg.
- Masz tylko plik CSV? Policz unikalność w [narzędziu DQ Profiler](/narzedzia/profil-danych/). Działa w przeglądarce, a plik nie jest nigdzie wysyłany.
- Pełny pomiar w sześciu wymiarach z listą reguł i planem naprawy to rezultat [audytu jakości danych](/audyt-data-quality/).
