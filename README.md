# Postgresql-ISO

PostgreSQL schema and seed data for publicly available ISO reference datasets.

## Structure

This repo includes a PostgreSQL DDL file `iso.sql` that defines and seeds the following tables:

- `iso.languages` ISO 639-1 list of languages
- `iso.language_names` Names of ISO 639-1 listed languages
- `iso.countries` ISO 3166 list of countries
- `iso.country_names` Names of ISO 3166 listed countries
- `iso.currencies` ISO 4217 list of currencies
- `iso.currency_names` Names of ISO 4217 listed currencies
- `iso.country_currencies` Many-to-many join table between countries and currencies

## Use

### Querying

### Referencing

## Installation

Run the `iso.sql` file against the database you want to install this schema to:

```
$ psql -U username database < iso.sql
```

## Updating

Rerunning the `iso.sql` file against the database you want to install the schema to should update the values with new ones, however this hasn't been well tested at this time.

```
$ psql -U username database < iso.sql
```

## Uninstallation

Everything installs into the `iso` schema, so dropping it will remove it from your database:

```
database=# DROP SCHEMA iso;
```

If you would like to remove any foreign keys you have against these tables, that can be achieved by adding the `CASCADE` keyword to the above `DROP SCHEMA` directive.

```
database=# DROP SCHEMA iso CASCADE;
```

## Contributing

All of the naming thus far has been in English, I'm intending on extending this project to clean up the English naming and include all endonyms. Additionally, I'm more than happy to accept PRs for exonyms in any languages that aren't currently included.
