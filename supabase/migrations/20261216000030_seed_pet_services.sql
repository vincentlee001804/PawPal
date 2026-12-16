-- Seed Explore directory listings so the mobile app has realistic data to
-- build and demo against (FR-EXP-11 fields; FR-ADM-14 seed content).
-- Text-based only (FR-EXP-12: no cover images). Categories and towns are
-- looked up by name — their ids are generated identities in
-- 20261202000010_seed_catalogues.sql.
-- NOTE: fictional demo businesses; phones use the fictional 555 prefix.

insert into public.pet_services
  (category_id, location_id, name, address, phone, whatsapp, hours,
   description, website_url, social_url, latitude, longitude,
   is_recommended)
values
  -- Veterinary Clinics
  ((select id from public.service_categories where name = 'Veterinary Clinics'),
   (select id from public.locations where town = 'Kuching'),
   'Kuching Animal Care Centre', 'Lot 212, Jalan Padungan, 93100 Kuching, Sarawak',
   '+60 82-555 010', '+60 12-555 0110', 'Mon–Sat 9:00–18:00; Sun 10:00–14:00',
   'Full-service small-animal clinic with surgery, dental care and vaccination programmes.',
   'https://kuchinganimalcare.example.com', null,
   1.5538, 110.3599, true),

  ((select id from public.service_categories where name = 'Veterinary Clinics'),
   (select id from public.locations where town = 'Kuching'),
   'Saradise Veterinary Clinic', 'G-07, Saradise Commercial Centre, Jalan Stutong, 93350 Kuching, Sarawak',
   '+60 82-555 020', '+60 13-555 0220', 'Daily 9:00–20:00',
   'Walk-in friendly clinic near Saradise with evening hours for working pet owners.',
   null, 'https://instagram.com/saradisevet.example', 1.5167, 110.3833, false),

  ((select id from public.service_categories where name = 'Veterinary Clinics'),
   (select id from public.locations where town = 'Miri'),
   'Miri Pet Hospital', '1124, Jalan North Yu Seng, 98000 Miri, Sarawak',
   '+60 85-555 030', null, 'Mon–Sat 8:30–17:30',
   'Veterinary hospital serving Miri and Brunei-border communities; overnight observation ward.',
   null, null, 4.4020, 113.9930, true),

  -- Pet Shops
  ((select id from public.service_categories where name = 'Pet Shops'),
   (select id from public.locations where town = 'Kuching'),
   'PawMart Kuching', 'Sublot 5, Jalan Song, 93350 Kuching, Sarawak',
   '+60 82-555 040', '+60 12-555 0440', 'Daily 10:00–21:00',
   'Pet supplies, premium kibble, aquariums and small-animal accessories.',
   'https://pawmart.example.com', 'https://facebook.com/pawmartkuching.example',
   1.5210, 110.3700, false),

  ((select id from public.service_categories where name = 'Pet Shops'),
   (select id from public.locations where town = 'Sibu'),
   'Sibu Pet Paradise', 'No. 88, Jalan Tuanku Osman, 96000 Sibu, Sarawak',
   '+60 84-555 050', null, 'Mon–Sat 9:30–19:00',
   'Neighbourhood pet shop with grooming corner and same-day supply orders.',
   null, null, 2.2880, 111.8310, false),

  -- Grooming Centres
  ((select id from public.service_categories where name = 'Grooming Centres'),
   (select id from public.locations where town = 'Kuching'),
   'Fluffy Tails Grooming Studio', '1st Floor, Lot 77, Jalan Tabuan, 93100 Kuching, Sarawak',
   '+60 82-555 060', '+60 11-555 0660', 'Tue–Sun 10:00–19:00 (Mon closed)',
   'Cat- and dog-friendly grooming studio; appointment-based with deshedding packages.',
   null, 'https://instagram.com/fluffytailskch.example', 1.5500, 110.3560, true),

  ((select id from public.service_categories where name = 'Grooming Centres'),
   (select id from public.locations where town = 'Bintulu'),
   'Bintulu Pet Spa & Grooming', 'Lot 3, Parkcity Commercial Centre, 97000 Bintulu, Sarawak',
   '+60 86-555 070', null, 'Daily 9:00–18:00',
   'Full grooming, medicated baths and flea treatment for dogs and cats.',
   null, null, 3.1710, 113.0350, false),

  -- Boarding & Pet Hotels
  ((select id from public.service_categories where name = 'Boarding & Pet Hotels'),
   (select id from public.locations where town = 'Miri'),
   'Miri Happy Paws Boarding', 'Lot 15, Jalan Bulan Sabit, 98000 Miri, Sarawak',
   '+60 85-555 080', '+60 14-555 0880', 'Daily 8:00–20:00 (pickup by appointment)',
   'Air-conditioned boarding suites with twice-daily walks and photo updates for owners.',
   null, 'https://facebook.com/happypawsmiri.example', 4.3970, 113.9900, false),

  ((select id from public.service_categories where name = 'Boarding & Pet Hotels'),
   (select id from public.locations where town = 'Kuching'),
   'Kuching Pet Hotel & Daycare', 'Lot 48, Jalan Batu Kawa, 93250 Kuching, Sarawak',
   '+60 82-555 090', '+60 16-555 0990', 'Mon–Sat 8:00–19:00',
   'Daycare and overnight boarding with webcam access and puppy socialisation sessions.',
   'https://kchpethotel.example.com', null, 1.4900, 110.3200, false),

  -- Pet Parks & Pet-Friendly Facilities
  ((select id from public.service_categories where name = 'Pet Parks & Pet-Friendly Facilities'),
   (select id from public.locations where town = 'Kuching'),
   'MBKS Dog Park, Padang Temenggong', 'Jalan Simpang Tiga, 93300 Kuching, Sarawak',
   null, null, 'Daily 6:00–22:00',
   'Open fenced dog park beside the MBKS field; shaded seating and water points.',
   null, null, 1.5490, 110.3420, false);
