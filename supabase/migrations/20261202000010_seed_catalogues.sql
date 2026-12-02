-- PawPal seed data: initial service categories and Sarawak town catalogue.
-- Traceability: FR-ADM-14 (initial categories = the five FR-EXP-01 categories),
-- FR-EXP-05/06 (predefined town list; no free-text location entry).

-- Initial service categories (FR-ADM-14 / FR-EXP-01). Ids are generated.
insert into public.service_categories (name, sort_order) values
  ('Veterinary Clinics', 1),
  ('Pet Shops', 2),
  ('Grooming Centres', 3),
  ('Boarding & Pet Hotels', 4),
  ('Pet Parks & Pet-Friendly Facilities', 5);

-- Predefined Sarawak town/city catalogue (FR-EXP-06).
-- SRS §12 open item: team must confirm the final catalogue and town-level
-- coordinates used for nearest sorting when GPS is unavailable.
-- Coordinates below are town-centre approximations for MVP.
insert into public.locations (town, latitude, longitude) values
  ('Kuching', 1.5533, 110.3592),
  ('Miri', 4.3995, 113.9914),
  ('Sibu', 2.2873, 111.8305),
  ('Bintulu', 3.1704, 113.0345),
  ('Sri Aman', 1.2376, 111.4621),
  ('Sarikei', 2.1277, 111.5219),
  ('Kapit', 2.0167, 112.9167),
  ('Limbang', 4.7586, 115.0096),
  ('Lawas', 4.8600, 115.4100),
  ('Mukah', 2.9000, 112.0833),
  ('Betong', 1.3833, 111.5333),
  ('Serian', 1.1667, 110.5667),
  ('Samarahan', 1.4667, 110.4500),
  ('Bau', 1.4167, 110.1500),
  ('Lundu', 1.6667, 109.8500),
  ('Marudi', 4.1833, 114.3167);
