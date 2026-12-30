\set ON_ERROR_STOP on
\pset format unaligned
\pset fieldsep ';'
\pset tuples_only on
SET search_path = fracht;
SELECT odswiez_miesiace();
\o :wyjscie
SELECT nazwa, ile, suma, round(suma * :paliwo / 100, 2), round(suma * (100 + :paliwo) / 100, 2) FROM miesiace WHERE miesiac = :'miesiac' ORDER BY nazwa;
\o
