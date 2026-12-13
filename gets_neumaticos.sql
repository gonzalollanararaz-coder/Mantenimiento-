-- GETs por modelo de equipo y neumáticos por equipo (Configuración → GETs / Neumáticos; app REPORTE → GETs y Llantas).
-- Carga inicial desde «Maestro de Equipos GETs Neumáticos.xlsx» (13/12/2026): solo se carga si la tabla está vacía.
-- Leen todos los usuarios con sesión; solo el administrador agrega, cambia o borra. Se puede ejecutar varias veces sin error.

create table if not exists public.pdm_get_modelo (
  id          bigint generated always as identity primary key,
  modelo      text not null,          -- modelo del equipo tal como empieza en el maestro (ej. PC390LC, D8, 966)
  sistema     text,                   -- implemento / aplicación: CUCHARON, RIPPER, DOZER, MARTILLO…
  cod_sap     text,                   -- código SAP del material
  descripcion text not null,
  nro_parte   text,
  cant        numeric,                -- cantidad requerida por juego
  orden       int,
  activo      boolean not null default true
);
create table if not exists public.pdm_neu_equipo (
  id          bigint generated always as identity primary key,
  equipo      text not null,          -- código del equipo (Cód. SAP del maestro, ej. ECV148)
  tipo_equipo text,
  marca       text,
  modelo      text,
  cod_sap     text,                   -- código SAP de la llanta
  descripcion text,
  medida      text not null,          -- medida que ve la app (ej. 325/95R24)
  cant        int,                    -- n° de llantas de esa medida en el equipo
  um          text,
  orden       int,
  activo      boolean not null default true
);

alter table public.pdm_get_modelo enable row level security;
grant select, insert, update, delete on public.pdm_get_modelo to authenticated;
drop policy if exists pdm_get_modelo_leer on public.pdm_get_modelo;
create policy pdm_get_modelo_leer on public.pdm_get_modelo for select to authenticated using (true);
drop policy if exists pdm_get_modelo_admin_ins on public.pdm_get_modelo;
create policy pdm_get_modelo_admin_ins on public.pdm_get_modelo for insert to authenticated
  with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));
drop policy if exists pdm_get_modelo_admin_upd on public.pdm_get_modelo;
create policy pdm_get_modelo_admin_upd on public.pdm_get_modelo for update to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));
drop policy if exists pdm_get_modelo_admin_del on public.pdm_get_modelo;
create policy pdm_get_modelo_admin_del on public.pdm_get_modelo for delete to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));

alter table public.pdm_neu_equipo enable row level security;
grant select, insert, update, delete on public.pdm_neu_equipo to authenticated;
drop policy if exists pdm_neu_equipo_leer on public.pdm_neu_equipo;
create policy pdm_neu_equipo_leer on public.pdm_neu_equipo for select to authenticated using (true);
drop policy if exists pdm_neu_equipo_admin_ins on public.pdm_neu_equipo;
create policy pdm_neu_equipo_admin_ins on public.pdm_neu_equipo for insert to authenticated
  with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));
drop policy if exists pdm_neu_equipo_admin_upd on public.pdm_neu_equipo;
create policy pdm_neu_equipo_admin_upd on public.pdm_neu_equipo for update to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));
drop policy if exists pdm_neu_equipo_admin_del on public.pdm_neu_equipo;
create policy pdm_neu_equipo_admin_del on public.pdm_neu_equipo for delete to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.rol = 'admin'));

-- Modo prueba: una cuenta DEMO lee pero no cambia
create or replace function public.zz_demo_cuenta()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles p where p.id = auth.uid() and coalesce(p.demo, false));
$$;
grant execute on function public.zz_demo_cuenta() to authenticated;
drop policy if exists zz_demo_pdm_get_modelo_ins on public.pdm_get_modelo;
create policy zz_demo_pdm_get_modelo_ins on public.pdm_get_modelo as restrictive for insert to authenticated with check (not public.zz_demo_cuenta());
drop policy if exists zz_demo_pdm_get_modelo_upd on public.pdm_get_modelo;
create policy zz_demo_pdm_get_modelo_upd on public.pdm_get_modelo as restrictive for update to authenticated using (not public.zz_demo_cuenta());
drop policy if exists zz_demo_pdm_get_modelo_del on public.pdm_get_modelo;
create policy zz_demo_pdm_get_modelo_del on public.pdm_get_modelo as restrictive for delete to authenticated using (not public.zz_demo_cuenta());
drop policy if exists zz_demo_pdm_neu_equipo_ins on public.pdm_neu_equipo;
create policy zz_demo_pdm_neu_equipo_ins on public.pdm_neu_equipo as restrictive for insert to authenticated with check (not public.zz_demo_cuenta());
drop policy if exists zz_demo_pdm_neu_equipo_upd on public.pdm_neu_equipo;
create policy zz_demo_pdm_neu_equipo_upd on public.pdm_neu_equipo as restrictive for update to authenticated using (not public.zz_demo_cuenta());
drop policy if exists zz_demo_pdm_neu_equipo_del on public.pdm_neu_equipo;
create policy zz_demo_pdm_neu_equipo_del on public.pdm_neu_equipo as restrictive for delete to authenticated using (not public.zz_demo_cuenta());

-- Carga inicial de GETs (solo si la tabla está vacía)
insert into public.pdm_get_modelo (modelo, sistema, cod_sap, descripcion, nro_parte, cant, orden)
select * from (values
  ('336DL', 'CUCHARON', '20036309', 'PUNTA CRUCIFORME DE PENETRACIÓN', '505-4113', 4, 1),
  ('336DL', 'CUCHARON', '20041788', 'PUNTA DE CUCHARON 597-6033', '597-6033', 4, 2),
  ('D8', 'RIPPER', '20027271', 'TIP - RIPPER', '9W-2451', 1, 3),
  ('D8', 'RIPPER', '20023484', 'SEGURO P/PIN PUNTA P/RIPPER D8N', '8E-4743', 1, 4),
  ('D8', 'RIPPER', '20038389', 'PIN GET ( PIN PARA PUNTA RIPPER)', '6Y3394', 1, 5),
  ('D8', 'DOZER', '20035507', 'CUCHILLAS LATERALES', '6Y-5540', 2, 6),
  ('D8', 'DOZER', '20035508', 'CUCHILLA CENTRAL (9 ORIFICIOS)', '460-4973', 1, 7),
  ('D8', 'DOZER', '20033882', 'CANTONERA DE LAMPON RH (7 ORIFICIOS)', '8E-4193', 1, 8),
  ('D8', 'DOZER', '20033883', 'CANTONERA DE LAMPON LH (7 ORIFICIOS)', '8E-4194', 1, 9),
  ('D8', 'DOZER', '20023485', 'PERNO D8', '4J-9058', 33, 10),
  ('D8', 'DOZER', '20023486', 'TUERCA 1" D8', '2J-3507', 33, 11),
  ('D8', 'DOZER', '20035697', 'ARANDELA PLANA', '5P-8250', 33, 12),
  ('D155AX', 'RIPPER', '20023542', 'PUNTA RIPPER (MKR155IR) 1757831230', 'HXD1757831230', 1, 13),
  ('D155AX', 'RIPPER', '20015744', 'PASADOR & RETEN (1757821740) 0924402508', 'HX0924402508', 1, 14),
  ('D155AX', 'RIPPER', '20034366', 'PROTECTOR BRAZO RIPPER', 'HXD1957821320', 1, 15),
  ('D155AX', 'RIPPER', '20015744', 'PASADOR DE PROTECTOR', 'HX0924402508', 2, 16),
  ('D155AX', 'DOZER', '10018714', 'CANTONERA RH 07 HCOS, (HCO 7/8") 1757122282', 'HX1757122282B', 1, 17),
  ('D155AX', 'DOZER', '10018713', 'CANTONERA LH 07 HCOS, (HCO 7/8") 1757122272', 'HX1757122272B', 1, 18),
  ('D155AX', 'DOZER', '10070329', 'PERNO HXA78314 8J2935', '8J2935', 14, 19),
  ('D155AX', 'DOZER', '20000834', 'TUERCA HXA78314 2J3505', '2J3505', 14, 20),
  ('D155AX', 'DOZER', '20037285', 'ARANDELA PLANA HX5P8249 - CR2614', 'CR2614', 14, 21),
  ('D155AX', 'DOZER', '20021681', 'CUCHILLA 07 HCOS 1757026310', 'HX1757026310B', 3, 22),
  ('D155AX', 'DOZER', '10070329', 'PERNO HXA78314 8J2935', '8J2935', 21, 23),
  ('D155AX', 'DOZER', '20000834', 'TUERCA HXA78314 2J3505', '2J3505', 21, 24),
  ('D155AX', 'DOZER', '20037285', 'ARANDELA PLANA HX5P8249 - CR2614', 'CR2614', 21, 25),
  ('PC390LC', 'CUCHARON', '20040195', 'PROTECTOR DE ALA', 'HXVS40', 4, 26),
  ('PC390LC', 'CUCHARON', '20039914', 'KIT PERNO Y TUERCA', 'HXAC10412', 8, 27),
  ('PC390LC', 'CUCHARON', '20041789', 'ADAPTADOR CENT. SOLD. P040, 2.0"', 'HX1050P040', 3, 28),
  ('PC390LC', 'CUCHARON', '20041790', 'ADAPTADOR LATERAL SOLD. P040, 2.0"', 'HX6050P040', 2, 29),
  ('PC390LC', 'CUCHARON', '20040803', 'PUNTA PESADA DE PENETRACIÓN KPRIME', 'HXP040RC', 5, 30),
  ('PC390LC', 'CUCHARON', '20040804', 'PASADOR RE-UTILIZABLE KPRIME', 'HXP040P', 5, 31),
  ('PC390LC', 'CUCHARON', '20039919', 'PUNTA PESADA DE PENETRACION HXKH40EX', 'HXKH40EX', 5, 32),
  ('PC390LC', 'CUCHARON', '20039920', 'PASADOR RE-UTILIZABLE KH40 HXKH40P', 'HXKH40P', 5, 33),
  ('PC390LC', 'CUCHARON', '20041791', 'ADJUSTMENT KIT', 'HX654010', 1, 34),
  ('PC390LC', 'CUCHARON', '10052518', 'TALONERA SOLDABLE CURVA', 'HXST002AT', 6, 35),
  ('PC390LC', 'CUCHARON', '20040716', 'PROTECTOR DE LABIO', 'HXWS60', 4, 36),
  ('PC390LC', 'CUCHARON', '20041939', 'PROTECTOR DE LABIO', 'HXWS60', 4, 37),
  ('PC390LC', 'CUCHARON', '20041792', 'PLATINA KVX 20X153X3000MM', 'PZKV135139', 4, 38),
  ('PC390LC', 'CUCHARON', '20041793', 'BARRA DESGASTE CHOCKYBAR CB40', 'HXCB40N', 2, 39),
  ('GD555-5', 'GENERAL', '20034030', 'PUNTA DE RIPPER D2347851121', 'D2347851121', 5, 40),
  ('GD555-5', 'GENERAL', '20034031', 'PASADOR D1137821170P', 'D1137821170P', 5, 41),
  ('GD555-5', 'GENERAL', '20040705', 'TOOTH 232-71-51320', '232-71-51320', 9, 42),
  ('GD555-5', 'GENERAL', '20042774', 'FAJA DE VENTILADOR 6732-81-3461', '6732-81-3461', 1, 43),
  ('GD555-5', 'GENERAL', '20000731', 'CUCHILLA 5D9559', '5D9559', 2, 44),
  ('GD555-5', 'GENERAL', '20038700', 'KIT PERNO Y TUERCA 5/8X2 1/2 A58212', 'A58212', 30, 45),
  ('GD555-5', 'GENERAL', '20038697', 'ARANDELA PLANA 5/8 5P8247', '5P8247', 30, 46),
  ('GD555-5', 'GENERAL', '20038701', 'KIT PERNO Y TUERCA 5/8X3 A58300', 'A58300', 7, 47),
  ('GD555-5', 'GENERAL', '20038697', 'ARANDELA PLANA 5/8 5P8247', '5P8247', 7, 48),
  ('420', 'BALDE POSTERIOR', '20007228', 'ADAPTER', '201-1234', 5, 49),
  ('420', 'BALDE POSTERIOR', '20000775', 'TIP IMPAC / UÑAS DE CUCHARON', '208-5235', 5, 50),
  ('420', 'BALDE POSTERIOR', '20023481', 'RETAINER / SEGURO DE PIN 201-1239', '201-1239', 5, 51),
  ('420', 'BALDE POSTERIOR', '20034192', 'PIN GET', '500-0269', 5, 52),
  ('420', 'CUCHARON DELANTERO', '20034778', 'NUT / TUERCA', '4K-0367', 8, 53),
  ('420', 'CUCHARON DELANTERO', '20023512', 'BOLT/ PERNO', '3F-5108', 8, 54),
  ('420', 'CUCHARON DELANTERO', '20037474', 'ARANDELA DURA', '8T-4122', 8, 55),
  ('420', 'CUCHARON DELANTERO', '20015360', 'CENTRO DE LA CUCHILLA (19MM)', '9W-8215', 2, 56),
  ('WA470-6R', 'CUCHARON', '20042285', 'PUNTA 4238471140RP2', '4238471140RP2', 9, 57),
  ('WA470-6R', 'CUCHARON', '20042286', 'SEGURO DE PUNTA D1757821740P', 'D1757821740P', 9, 58),
  ('WA470-6R', 'CUCHARON', '20039910', 'PUNTA ROCK PENETRATOR HXK25RP2', 'HXK25RP2', null, 59),
  ('WA470-6R', 'CUCHARON', '20039912', 'SEGURO DE PUNTA K25 HXKP25C', 'HXKP25C', null, 60),
  ('WA470-6R', 'CUCHARON', '20035694', 'CUCHILLA CENTRAL 4218381110B', 'HX4218381110B', 6, 61),
  ('WA470-6R', 'CUCHARON', '20035695', 'CUCHILLA LATERAL 4218381120B', 'HX4218381120B', 2, 62),
  ('WA470-6R', 'CUCHARON', '20042081', 'KIT PERNO Y TUERCA HXA10312', 'HXA10312', 16, 63),
  ('WA470-6R', 'CUCHARON', '20042082', 'ARANDELA PLANA HX5P8250', 'HX5P8250', 16, 64),
  ('WA470-6R', 'CUCHARON', '20042083', 'KIT PERNO Y TUERCA CONICA HXAC78400', 'HXAC78400', 25, 65),
  ('WA470-6R', 'CUCHARON', '20023515', 'WASHER / ARANDELA HX5P8249', 'HX5P8249', 25, 66),
  ('WA470-6R', 'CUCHARON', '10050866', 'PERNO C/TUERCA 7/8" X 3-1 HXA 78314', 'HXA78314', 4, 67),
  ('WA470-6R', 'CUCHARON', '20021724', 'ARANDELA PLANA 7/8" 01643-32260', '01643-32260', 4, 68),
  ('WA470-6R', 'CUCHARON', '20042282', 'ADAPTER EMPERN. CENTRAL D4238471111', 'D4238471111', 7, 69),
  ('WA470-6R', 'CUCHARON', '20042284', 'ADAPTER EMPERN. LADO RH D4238471131', 'D4238471131', 1, 70),
  ('WA470-6R', 'CUCHARON', '20042283', 'ADAPTER EMPERN. LADO LH D4238471121', 'D4238471121', 1, 71),
  ('966', 'CUCHARON', '20042362', 'TIP AS - HVY P 505-3990', '505-3990', 8, 72),
  ('966', 'CUCHARON', null, 'SEGMENTO', '313-5550', 7, 73),
  ('966', 'CUCHARON', '20000793', 'NUT 3K-9770', '3K-9770', 14, 74),
  ('966', 'CUCHARON', '20016802', 'BOLT 5P-8823', '5P-8823', 14, 75),
  ('966', 'CUCHARON', '20042356', 'ADAPTER CTR', '505-4044', 6, 76),
  ('966', 'CUCHARON', '20042358', 'ADAPTER RH', '505-4045', 1, 77),
  ('966', 'CUCHARON', '20042357', 'ADAPTER LH', '505-4046', 1, 78),
  ('966', 'CUCHARON', '20023495', 'LOCK NUT 2J-5997', '2J-5997', 4, 79),
  ('966', 'CUCHARON', '20023520', 'BOLT 5P-8823', '5P-8823', 4, 80),
  ('966', 'CUCHARON', '20000794', 'NUT 5P-8362', '5P-8362', 12, 81),
  ('966', 'CUCHARON', '20033003', 'BOLT 5P-8361', '5P-8361', 12, 82),
  ('966', 'CUCHARON', '20014093', 'BOLT 5P-8361', '5P-8361', 12, 83),
  ('UGH 3300', 'MARTILLO', '10072543', 'PUNTA P/MARTILLO HIDRAULICO UG3300', null, 1, 84),
  ('UG400', 'MARTILLO', '20034621', 'PUNTA P/MARTILLO HIDRAULICO UG400', null, 1, 85),
  ('JTHB350', 'MARTILLO', '20042486', 'PUNTA P/MARTILLO HIDRAULICO KOMATSU', '415192414', 1, 86),
  ('JTHB350', 'MARTILLO', '10076811', 'GRASA PARA MARTILLO STGR001', 'STGR001', 1, 87),
  ('MARTILLO CAT', 'MARTILLO', '20036248', 'PUNTA 566-1539 (374-7055)', null, null, 88),
  ('MARTILLO CAT', 'MARTILLO', '20036302', 'CARTUCHO GRASA 317-8491', null, null, 89),
  ('D275AX', 'RIPPER', '20042286', 'PASADOR & RETEN 924402508 (D1757821740P)', 'D1757821740P', 1, 90),
  ('D275AX', 'RIPPER', '20042295', 'PUNTA RIPPER 195-78-21331HX', '195-78-21331HX', 1, 91),
  ('D275AX', 'RIPPER', '20042281', 'PROTECTOR RIPPER 17M-78-21330', '17M-78-21330', 1, 92),
  ('D275AX', 'DOZER', '20042277', 'CANTONERA RH 07 HCOS 17M-71-21940RH', '17M-71-21940RH', 1, 93),
  ('D275AX', 'DOZER', '20042276', 'CANTONERA LH 07 HCOS 17M-71-21930LH', '17M-71-21930LH', 1, 94),
  ('D275AX', 'DOZER', '20042280', 'KIT PERNO & TUERCA A10400', 'A10400', 35, 95),
  ('D275AX', 'DOZER', '20020412', 'ARANDELA PLANA 01643-22460', '01643-22460', 35, 96),
  ('D275AX', 'DOZER', '20042278', 'CUCHILLA CENTRAL 195-71-11654B', '195-71-11654B', 1, 97),
  ('D275AX', 'DOZER', '20042279', 'CUCHILLA LATERAL 17M-71-21550B', '17M-71-21550B', 2, 98),
  ('D275AX', 'DOZER', '20020412', 'ARANDELA 01643-22460', '01643-22460', 17, 99),
  ('WB93R-5E0', 'CUCHARON DELANTERO', '20042482', 'CUCHILLA WB93-97 DOBLE BISEL', 'HX47R620508Z', 1, 100),
  ('WB93R-5E0', 'CUCHARON DELANTERO', '10026410', 'KIT PERNO Y TUERCA 5/8 X 2-1/4"', 'HXA58214', 8, 101),
  ('WB93R-5E0', 'CUCHARON DELANTERO', '20038697', 'ARANDELA PLANA DE 5/8''''', 'HX5P8247', 8, 102),
  ('WB93R-5E0', 'CUCHARON DELANTERO', '20039905', 'PUNTA CENTRAL (EMPERNADA)', 'HX42N8331390', 8, 103),
  ('WB93R-5E0', 'CUCHARON DELANTERO', '20036785', 'KIT PERNO Y TUERCA 5/8’’ X 2-3/4’’', 'HXA58234', 16, 104),
  ('WB93R-5E0', 'CUCHARON DELANTERO', '20036786', 'ARANDELA PLANA DE 5/8''''', 'HX5P8247', 16, 105),
  ('WB93R-5E0', 'CUCHARON POSTERIOR', '20039905', 'PUNTA CENTRAL (EMPERNADA)', 'HX42N8331390', 2, 106),
  ('WB93R-5E0', 'CUCHARON POSTERIOR', '20039906', 'PUNTA CANTONERA LH', 'HX42N8121220', 1, 107),
  ('WB93R-5E0', 'CUCHARON POSTERIOR', '20039907', 'PUNTA CANTONERA RH', 'HX42N8121230', 1, 108),
  ('WB93R-5E0', 'CUCHARON POSTERIOR', '20036785', 'KIT PERNO Y TUERCA 5/8’’ X 2-3/4’’', 'HXA58234', 8, 109),
  ('WB93R-5E0', 'CUCHARON POSTERIOR', '20036786', 'ARANDELA PLANA DE 5/8''''', 'HX5P8247', 8, 110),
  ('WB93R-5E0', 'CUCHARON POSTERIOR', '20042483', 'PERNO PARA PUNTA CANTONERA', 'KT0101061645', 4, 111),
  ('WB93R-5E0', 'CUCHARON POSTERIOR', '20042484', 'TUERCA PARA PUNTA CANTONERA', 'KT0158001613', 4, 112)
) v(modelo, sistema, cod_sap, descripcion, nro_parte, cant, orden)
where not exists (select 1 from public.pdm_get_modelo);

-- Carga inicial de neumáticos (solo si la tabla está vacía)
insert into public.pdm_neu_equipo (equipo, tipo_equipo, marca, modelo, cod_sap, descripcion, medida, cant, um, orden)
select * from (values
  ('ECF044', 'CARGADOR FRONTAL', 'CATERPILLAR', '966', '20016081', 'LLANTA 23.5R25', '23.5R25', 4, 'UND', 1),
  ('EMN024', 'MOTONIVELADORA', 'CATERPILLAR', '140K', '20003138', 'LLANTA G.Y. G-3 14.00-24X16', '14.00-24', 4, 'PZA', 2),
  ('EPR016', 'RETROEXCAVADORA', 'CATERPILLAR', '420', '20027125', 'LLANTA 12.5/80X18', '12.5/80X18', 2, 'UND', 3),
  ('EPR016', 'RETROEXCAVADORA', 'CATERPILLAR', '420', '20003157', 'LLANTA 19.5-24-R4', '19.5-24', 2, 'UND', 4),
  ('EPR017', 'RETROEXCAVADORA', 'KOMATSU', 'WB93R-5E0', '20027125', 'LLANTA 12.5/80X18', '12.5/80X18', 2, 'UND', 5),
  ('EPR017', 'RETROEXCAVADORA', 'KOMATSU', 'WB93R-5E0', '20037011', 'LLANTA 16.9-28', '16.9-28', 2, 'UND', 6),
  ('EPR018', 'RETROEXCAVADORA', 'KOMATSU', 'WB93R-5E0', '20027125', 'LLANTA 12.5/80X18', '12.5/80X18', 2, 'UND', 7),
  ('EPR018', 'RETROEXCAVADORA', 'KOMATSU', 'WB93R-5E0', '20037011', 'LLANTA 16.9-28', '16.9-28', 2, 'UND', 8),
  ('ERA040', 'RODILLO VIBRATORIO', 'BOMAG', 'BW220-D5', '20036135', 'LLANTA TIPO R-3 23.1X26 12PR', '23.1X26', 2, 'UND', 9),
  ('ERA041', 'RODILLO VIBRATORIO', 'BOMAG', 'BW220-D5', '20036135', 'LLANTA TIPO R-3 23.1X26 12PR', '23.1X26', 2, 'UND', 10),
  ('ECT047', 'CAMION GRUA', 'VOLVO', 'FMX8X4 R', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 11),
  ('ECT048', 'CAMION GRUA', 'VOLVO', 'FMX 8X4 R', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 12),
  ('ECT049', 'CAMION DOBLE CABINA', 'HINO', 'DUTRO 616', '10076611', 'LLANTA 7.00R16', '7.00R16', 6, 'UND', 13),
  ('ECT050', 'CAMION DOBLE CABINA', 'HINO', 'DUTRO 616', '10076611', 'LLANTA 7.00R16', '7.00R16', 6, 'UND', 14),
  ('ECT051', 'CAMIÓN LUBRICADOR', 'HINO', 'DUTRO 816', '20003160', 'LLANTA 215/75R17.5', '215/75R17.5', 6, 'UND', 15),
  ('ECC012', 'CAMION CISTERNA', 'VOLVO', 'VM 6X4 R', '20023968', 'LLANTA 12R22.5', '12R22.5', 8, 'UND', 16),
  ('ECC013', 'CAMION CISTERNA', 'VOLVO', 'VM 6X4 R', '20023968', 'LLANTA 12R22.5', '12R22.5', 8, 'UND', 17),
  ('ECV140', 'CAMION VOLQUETE', 'SCANIA', 'G 540 B8x4', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 18),
  ('ECV141', 'CAMION VOLQUETE', 'SCANIA', 'G 540 B8x4', '20039524', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 19),
  ('ECV142', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 20),
  ('ECV143', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 21),
  ('ECV144', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 22),
  ('ECV145', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 23),
  ('ECV146', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 24),
  ('ECV147', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 25),
  ('ECV148', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 26),
  ('ECV149', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20039524', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 27),
  ('ECV150', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 28),
  ('ECV151', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20041762', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 29),
  ('ECV152', 'CAMION VOLQUETE', 'SCANIA', '20M3 G 540 B8x4HZ', '20039524', 'LLANTA 325/95R24', '325/95R24', 12, 'UND', 30),
  ('EPU146', 'CAMIONETA PICK UP', 'TOYOTA', 'HILUX 4x4 D/C 1GD M/', '20034139', 'LLANTA RADIAL 265/65-R17', '265/65-R17', 4, 'UND', 31),
  ('EPU147', 'CAMIONETA PICK UP', 'TOYOTA', 'HILUX 4x4 D/C 1GD M/', '20034139', 'LLANTA RADIAL 265/65-R17', '265/65-R17', 4, 'UND', 32),
  ('EPU148', 'CAMIONETA PICK UP', 'TOYOTA', 'HILUX 4x4 D/C 1GD M/', '20034139', 'LLANTA RADIAL 265/65-R17', '265/65-R17', 4, 'UND', 33),
  ('EPU149', 'CAMIONETA PICK UP', 'TOYOTA', 'HILUX 4x4 D/C 1GD M/', '20034139', 'LLANTA RADIAL 265/65-R17', '265/65-R17', 4, 'UND', 34),
  ('EPU150', 'CAMIONETA PICK UP', 'TOYOTA', 'HILUX 4x4 D/C 1GD M/', '20034139', 'LLANTA RADIAL 265/65-R17', '265/65-R17', 4, 'UND', 35),
  ('EVP006', 'MINIVAN - FURGONETA', 'MERCEDES-BENZ', 'SPRINTER 514CDI/C432', '20026626', 'LLANTA 205R16C', '205R16C', 6, 'UND', 36),
  ('EVP007', 'MINIVAN - FURGONETA', 'MERCEDES-BENZ', 'SPRINTER 414CDI/C432', '20042408', 'LLANTA MT 225/75 R16', '225/75R16', 4, 'PZA', 37),
  ('EVP008', 'MINIVAN - FURGONETA', 'MERCEDES-BENZ', 'SPRINTER 414CDI/C432', '20042408', 'LLANTA MT 225/75 R16', '225/75R16', 4, 'PZA', 38),
  ('EVP009', 'MINIVAN - FURGONETA', 'MERCEDES-BENZ', 'SPRINTER 414CDI/C432', '20042408', 'LLANTA MT 225/75 R16', '225/75R16', 4, 'PZA', 39),
  ('EVP010', 'MINIVAN - FURGONETA', 'MERCEDES-BENZ', 'SPRINTER 414CDI/C432', '20042408', 'LLANTA MT 225/75 R16', '225/75R16', 4, 'PZA', 40),
  ('EVP011', 'MINIVAN - FURGONETA', 'MERCEDES-BENZ', 'SPRINTER 414CDI/C432', '20042408', 'LLANTA MT 225/75 R16', '225/75R16', 4, 'PZA', 41),
  ('EVP012', 'MINIVAN - FURGONETA', 'MERCEDES-BENZ', 'SPRINTER 514CDI/C432', '20026626', 'LLANTA 205R16C', '205R16C', 6, 'UND', 42),
  ('EVP013', 'MINIVAN - FURGONETA', 'MERCEDES-BENZ', 'SPRINTER 514CDI/C432', '20026626', 'LLANTA 205R16C', '205R16C', 6, 'UND', 43),
  ('EVP014', 'MINIVAN - FURGONETA', 'MERCEDES-BENZ', 'SPRINTER 514CDI/C432', '20026626', 'LLANTA 205R16C', '205R16C', 6, 'UND', 44)
) v(equipo, tipo_equipo, marca, modelo, cod_sap, descripcion, medida, cant, um, orden)
where not exists (select 1 from public.pdm_neu_equipo);
