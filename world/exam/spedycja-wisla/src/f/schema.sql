SET search_path = fracht, public;
CREATE TEXT SEARCH DICTIONARY fracht.wisla_syn (TEMPLATE = synonym, SYNONYMS = wisla);
CREATE TEXT SEARCH DICTIONARY fracht.wisla_prosty (TEMPLATE = simple, STOPWORDS = wisla);
CREATE TEXT SEARCH CONFIGURATION fracht.polski (COPY = pg_catalog.simple);
ALTER TEXT SEARCH CONFIGURATION fracht.polski ALTER MAPPING FOR asciiword, word, hword, hword_part WITH fracht.wisla_syn, fracht.wisla_prosty;
CREATE TABLE uzytkownicy (login text PRIMARY KEY, haslo text NOT NULL, imie text, aktywny boolean DEFAULT true);
CREATE TABLE klienci (id serial PRIMARY KEY, nazwa text NOT NULL, nip text);
CREATE TABLE zlecenia (id serial PRIMARY KEY, numer text UNIQUE, klient int REFERENCES klienci, opis text, waga numeric, cena numeric(12,2), data date);
CREATE SEQUENCE numer_gda START 1; CREATE SEQUENCE numer_lodz START 1;
CREATE TABLE archiwum (rok int, numer text, opis text) TABLESPACE stare;
CREATE FUNCTION kontrola_nip() RETURNS trigger LANGUAGE plpython3u AS $$
import wislanip
if TD["new"]["nip"] and not wislanip.dobry(TD["new"]["nip"]):
    plpy.error("suma kontrolna " + TD["new"]["nip"], sqlstate="P0001")
$$;
CREATE TRIGGER nip BEFORE INSERT OR UPDATE ON klienci FOR EACH ROW EXECUTE FUNCTION kontrola_nip();
CREATE FUNCTION nadaj_numer() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.numer IS NULL THEN
    NEW.numer := current_setting('wisla.oddzial') || '/' || extract(year from NEW.data)::int || '/' || lpad(nextval('fracht.numer_gda')::text, 5, '0');
  END IF; RETURN NEW;
END $$;
CREATE TRIGGER numer BEFORE INSERT ON zlecenia FOR EACH ROW EXECUTE FUNCTION nadaj_numer();
CREATE MATERIALIZED VIEW miesiace AS SELECT to_char(z.data,'YYYY-MM') AS miesiac, k.nazwa, count(*) AS ile, sum(z.cena) AS suma, sum(z.waga) AS waga FROM zlecenia z JOIN klienci k ON k.id=z.klient GROUP BY 1,2;
CREATE FUNCTION odswiez_miesiace() RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path = fracht AS 'REFRESH MATERIALIZED VIEW fracht.miesiace';
