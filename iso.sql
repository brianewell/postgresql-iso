-- Create ISO Schema
CREATE SCHEMA IF NOT EXISTS iso;
COMMENT ON SCHEMA iso IS 'Various ISO code tables';

-- Create Name Domain
CREATE DOMAIN iso.name AS text NOT NULL CONSTRAINT invalid_whitespace CHECK(VALUE = trim(VALUE)) CONSTRAINT invalid_length CHECK(length(VALUE) BETWEEN 1 AND 64);
CREATE DOMAIN iso.alpha_2 AS text NOT NULL CONSTRAINT invalid_alpha_2_code CHECK(VALUE ~ '^[a-z]{2}$');
CREATE DOMAIN iso.alpha_3 AS text NOT NULL CONSTRAINT invalid_alpha_3_code CHECK(VALUE ~ '^[a-z]{3}$');

-- Create Languages Table
CREATE TABLE IF NOT EXISTS iso.languages (
	language_id smallint PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
	code        iso.alpha_2
);
CLUSTER iso.languages USING languages_pkey;
COMMENT ON TABLE iso.languages IS 'ISO 639-1 list of languages';
COMMENT ON COLUMN iso.languages.language_id IS 'ISO 639-1 surrogate key';
COMMENT ON COLUMN iso.languages.code IS 'ISO 639-1 alpha-2 language codes';

-- Create LanguageNames Table
CREATE TABLE IF NOT EXISTS iso.language_names (
	object_id   smallint REFERENCES iso.languages,
	language_id smallint REFERENCES iso.languages,
	name        iso.name,

	PRIMARY KEY(object_id, language_id)
);
CREATE INDEX IF NOT EXISTS language_names_language_id_idx ON iso.language_names(language_id);
CLUSTER iso.language_names USING language_names_pkey;
COMMENT ON TABLE iso.language_names IS 'Names of ISO 639-1 listed languages';
COMMENT ON COLUMN iso.language_names.object_id IS 'Language that is being named';
COMMENT ON COLUMN iso.language_names.language_id IS 'Language that is doing the naming';
COMMENT ON COLUMN iso.language_names.name IS 'Name of language object_id as provided by language_id';

-- Create Countries Table
CREATE TABLE IF NOT EXISTS iso.countries (
	country_id smallint PRIMARY KEY,
	code       iso.alpha_2
);
CLUSTER iso.countries USING countries_pkey;
COMMENT ON TABLE iso.countries IS 'ISO 3166 list of countries';
COMMENT ON COLUMN iso.countries.country_id IS 'ISO 3166 numeric identifier';
COMMENT ON COLUMN iso.countries.code IS 'ISO 3166 alpha-2 identifier';

-- Create CountryNames Table
CREATE TABLE IF NOT EXISTS iso.country_names (
	country_id  smallint REFERENCES iso.countries,
	language_id smallint REFERENCES iso.languages,
	name        iso.name,

	PRIMARY KEY(country_id, language_id)
);
CREATE INDEX IF NOT EXISTS country_names_language_id_idx ON iso.country_names(language_id);
CLUSTER iso.country_names USING country_names_pkey;
COMMENT ON TABLE iso.country_names IS 'Names of ISO 3166 listed countries';
COMMENT ON COLUMN iso.country_names.country_id IS 'ISO 3166 numeric identifier';
COMMENT ON COLUMN iso.country_names.language_id IS 'ISO 639-1 surrogate key';
COMMENT ON COLUMN iso.country_names.name IS 'Name of country country_id, as provided by language_id';

-- Create Currencies Table
CREATE TABLE IF NOT EXISTS iso.currencies (
	currency_id smallint PRIMARY KEY,
	minor_unit  smallint NOT NULL DEFAULT 0 CHECK(minor_unit BETWEEN 0 AND 4),
	code        iso.alpha_3
);
CLUSTER iso.currencies USING currencies_pkey;
COMMENT ON TABLE iso.currencies IS 'ISO 4217 list of currencies';
COMMENT ON COLUMN iso.currencies.currency_id IS 'ISO 4217 numeric identifier';
COMMENT ON COLUMN iso.currencies.minor_unit IS 'decimal accuracy of the currency';
COMMENT ON COLUMN iso.currencies.code IS 'ISO 4217 alpha-3 identifier';

-- Create CurrencyNames Table
CREATE TABLE IF NOT EXISTS iso.currency_names (
	currency_id smallint REFERENCES iso.currencies,
	language_id smallint REFERENCES iso.languages,
	name        iso.name,

	PRIMARY KEY(currency_id, language_id)
);
CREATE INDEX IF NOT EXISTS currency_names_language_id_idx ON iso.currency_names(language_id);
CLUSTER iso.currency_names USING currency_names_pkey;
COMMENT ON TABLE iso.currency_names IS 'Names of ISO 4217 listed currencies';
COMMENT ON COLUMN iso.currency_names.currency_id IS 'ISO 4217 numeric identifier';
COMMENT ON COLUMN iso.currency_names.language_id IS 'ISO 639-1 surrogate key';
COMMENT ON COLUMN iso.currency_names.name IS 'Name of currency currency_id, as provided by language_id';

-- Create CountryCurrencies Table
CREATE TABLE IF NOT EXISTS iso.country_currencies (
	country_id  smallint REFERENCES iso.countries,
	currency_id smallint REFERENCES iso.currencies,

	PRIMARY KEY(country_id, currency_id)
);
CREATE INDEX IF NOT EXISTS country_currencies_currency_id_idx ON iso.country_currencies(currency_id);
CLUSTER iso.country_currencies USING country_currencies_pkey;
COMMENT ON TABLE iso.country_currencies IS 'Many-to-many join table between countries and currencies';
COMMENT ON COLUMN iso.country_currencies.country_id IS 'ISO 3166 numeric identifier';
COMMENT ON COLUMN iso.country_currencies.currency_id IS 'ISO 4217 numeric identifier';

-- Import Languages
DROP TABLE IF EXISTS import_languages;
CREATE TEMPORARY TABLE import_languages (
	lang text NOT NULL CHECK(lang ~ '^[a-z]{2}$'),
	code text NOT NULL CHECK(code ~ '^[a-z]{2}$'),
	name iso.name
);
\copy import_languages FROM 'data/iso.languages.csv' WITH(FORMAT CSV, HEADER MATCH)

WITH import AS (SELECT lang AS code FROM import_languages UNION SELECT code FROM import_languages ORDER BY code)
MERGE INTO iso.languages USING import ON languages.code = import.code WHEN NOT MATCHED THEN INSERT (code)VALUES(import.code);

WITH import AS (
	SELECT objects.language_id AS object_id, languages.language_id, name FROM import_languages
	JOIN iso.languages objects ON import_languages.code = objects.code
	JOIN iso.languages ON import_languages.lang = languages.code ORDER BY 1,2
) MERGE INTO iso.language_names USING import ON language_names.object_id = import.object_id AND language_names.language_id = import.language_id
	WHEN NOT MATCHED THEN INSERT (object_id, language_id, name)VALUES(import.object_id, import.language_id, import.name);

DROP TABLE import_languages;

-- Import Countries
DROP TABLE IF EXISTS import_countries;
CREATE TEMPORARY TABLE import_countries (
	num  smallint NOT NULL CHECK(num BETWEEN 1 AND 1000),
	lang text NOT NULL CHECK(lang ~ '^[a-z]{2}$'),
	code text NOT NULL CHECK(code ~ '^[a-z]{2}$'),
	name iso.name
);
\copy import_countries(lang,code,num,name) FROM 'data/iso.countries.csv' WITH(FORMAT CSV, HEADER MATCH)

WITH import AS (SELECT DISTINCT num, code FROM import_countries ORDER BY num)
MERGE INTO iso.countries USING import ON countries.country_id = import.num WHEN NOT MATCHED THEN INSERT (country_id, code)VALUES(import.num, import.code);

WITH import AS (
	SELECT num AS country_id, languages.language_id, name FROM import_countries
	JOIN iso.languages ON lang = languages.code ORDER BY 1,2
) MERGE INTO iso.country_names USING import ON country_names.country_id = import.country_id AND country_names.language_id = import.language_id
	WHEN NOT MATCHED THEN INSERT (country_id, language_id, name)VALUES(import.country_id, import.language_id, import.name);

DROP TABLE import_countries;

-- Import Currencies
DROP TABLE IF EXISTS import_currencies;
CREATE TEMPORARY TABLE import_currencies (
	num        smallint NOT NULL CHECK(num BETWEEN 1 AND 1000),
	minor_unit smallint NOT NULL CHECK(minor_unit BETWEEN 0 AND 4),
	lang       text NOT NULL CHECK(lang ~ '^[a-z]{2}$'),
	code       text NOT NULL CHECK(code ~ '^[a-z]{3}$'),
	name       iso.name
);
\copy import_currencies(lang,code,minor_unit,num,name) FROM 'data/iso.currencies.csv' WITH(FORMAT CSV, HEADER MATCH);

WITH import AS (SELECT DISTINCT ON (num,code) num, minor_unit, code FROM import_currencies ORDER BY num)
MERGE INTO iso.currencies USING import ON currencies.currency_id = import.num WHEN NOT MATCHED THEN INSERT (currency_id, minor_unit, code)VALUES(import.num, import.minor_unit, import.code);

WITH import AS (
	SELECT num AS currency_id, languages.language_id, name FROM import_currencies
	JOIN iso.languages ON lang = languages.code ORDER BY 1,2
) MERGE INTO iso.currency_names USING import ON currency_names.currency_id = import.currency_id AND currency_names.language_id = import.language_id
	WHEN NOT MATCHED THEN INSERT (currency_id, language_id, name)VALUES(import.currency_id, import.language_id, import.name);

DROP TABLE import_currencies;

-- Import Country Currencies
\copy iso.country_currencies FROM 'data/iso.country_currencies.csv' WITH(FORMAT CSV, HEADER MATCH);
