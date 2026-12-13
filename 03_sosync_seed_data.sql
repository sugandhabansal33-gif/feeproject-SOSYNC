-- ============================================================================
-- 03_sosync_seed_data.sql
-- Idempotent Chandigarh seed data for SOSync ER diagram tables.
-- Run THIRD in Supabase Dashboard -> SQL Editor (after 02_sosync_rls_policies.sql).
-- ============================================================================

-- 1. Locations
INSERT INTO public.locations (location_id, address, latitude, longitude, area, city)
VALUES
  ('a1000000-0000-4000-8000-000000000001', 'Sector 12 Medical Campus', 30.7624, 76.7723, 'Sector 12', 'Chandigarh'),
  ('a1000000-0000-4000-8000-000000000002', 'Sector 32 Hospital Complex', 30.7065, 76.7725, 'Sector 32', 'Chandigarh'),
  ('a1000000-0000-4000-8000-000000000003', 'Sector 62 Phase 8', 30.6948, 76.7324, 'Sector 62 (Mohali)', 'Mohali'),
  ('a1000000-0000-4000-8000-000000000004', 'Phase 6 Near Civil Hospital', 30.7258, 76.7214, 'Phase 6 (Mohali)', 'Mohali'),
  ('a1000000-0000-4000-8000-000000000005', 'Sector 22 Main Market Light Point', 30.7390, 76.7590, 'Sector 22', 'Chandigarh'),
  ('a1000000-0000-4000-8000-000000000006', 'Sector 43 Commercial Complex', 30.7140, 76.7230, 'Sector 43', 'Chandigarh'),
  ('a1000000-0000-4000-8000-000000000007', 'Sector 15 Market Corridor', 30.7460, 76.7960, 'Sector 15', 'Chandigarh'),
  ('a1000000-0000-4000-8000-000000000008', 'Sector 35 Food Plaza', 30.7190, 76.7420, 'Sector 35', 'Chandigarh')
ON CONFLICT (location_id) DO NOTHING;

-- 2. Agencies
INSERT INTO public.agencies (agency_id, code, name, contact_number, location, location_id, type, status, units_available, personnel_count, active_case, destination, eta, latitude, longitude)
VALUES
  ('b1000000-0000-4000-8000-000000000001', 'POL-17', 'Sector 17 Police Station', '+91 172 270 0100', 'Sector 17, Chandigarh', NULL, 'Police', 'Dispatched', 8, 28, 'Traffic Collision Sector 22', 'Sector 22 Junction', '4 Min', 30.7431, 76.7790),
  ('b1000000-0000-4000-8000-000000000002', 'POL-34', 'Sector 34 Police Station', '+91 172 260 0100', 'Sector 34, Chandigarh', NULL, 'Police', 'Active Patrol', 6, 22, 'Patrol Duty Sector 35', 'Sector 35 Market', '--', 30.7225, 76.7680),
  ('b1000000-0000-4000-8000-000000000003', 'POL-HQ', 'Chandigarh Police HQ', '+91 172 274 0100', 'Sector 9, Chandigarh', NULL, 'Police', 'Alert Ready', 15, 60, 'City VIP Escort & Monitoring', 'Command HQ', '--', 30.7580, 76.8040),
  ('b1000000-0000-4000-8000-000000000004', 'FS-17', 'Sector 17 Fire Station', '+91 172 270 0101', 'Sector 17, Chandigarh', NULL, 'Fire', 'Dispatched', 4, 22, 'Structure Fire Industrial Area', 'Industrial Area Phase 1', '6 Min', 30.7410, 76.7820),
  ('b1000000-0000-4000-8000-000000000005', 'FS-IA', 'Industrial Area Fire Station', '+91 172 265 0101', 'Industrial Area Phase 1', NULL, 'Fire', 'Alert Ready', 6, 30, 'None - Standby Readiness', 'Fire Station Base', '--', 30.7050, 76.8010),
  ('b1000000-0000-4000-8000-000000000006', 'AGY-AMB-01', 'Chandigarh Ambulance Fleet', '+91 172 108 0000', 'Sector 22 Hub, Chandigarh', 'a1000000-0000-4000-8000-000000000005', 'Ambulance', 'Active', 5, 18, 'Emergency Medical Dispatch', 'Citywide', '--', 30.7350, 76.7550),
  ('b1000000-0000-4000-8000-000000000007', 'AGY-CMD-01', 'SOSync Central Command', '+91 172 112 0000', 'Sector 17 Command Center', NULL, 'Command', 'Operational', 12, 24, '24/7 Dispatch Grid', 'HQ', '--', 30.7333, 76.7794)
ON CONFLICT (code) DO NOTHING;

-- 3. MedicalFacilities (update image_url after Storage upload in 04_sosync_storage.sql)
INSERT INTO public.medical_facilities (hospital_id, code, name, type, address, sector, phone, latitude, longitude, location_id, availability, rating, distance_label, specialties, image_url, image_caption)
VALUES
  ('d1000000-0000-4000-8000-000000000001', 'HOSP-01', 'PGIMER Chandigarh', 'Trauma Center', 'Madhya Marg, Sector 12', 'Sector 12', '+91 172 274 7585', 30.7624, 76.7723, 'a1000000-0000-4000-8000-000000000001', 'Available', 4.9, '1.2 KM', ARRAY['Trauma', 'Burns', 'Neurology', 'ICU'], '/hospital-illustrations/pgimer-illustration.png', 'AI-generated illustrative hospital visual (not an actual photograph)'),
  ('d1000000-0000-4000-8000-000000000002', 'HOSP-02', 'GMCH Sector 32', 'Hospital', 'Chandi Path, Sector 32', 'Sector 32', '+91 172 266 5253', 30.7065, 76.7725, 'a1000000-0000-4000-8000-000000000002', 'Available', 4.7, '3.5 KM', ARRAY['Cardiology', 'Emergency', 'Burns'], '/hospital-illustrations/gmch-illustration.png', 'AI-generated illustrative hospital visual (not an actual photograph)'),
  ('d1000000-0000-4000-8000-000000000003', 'HOSP-03', 'Fortis Hospital Mohali', 'Specialty', 'Sector 62, Sahibzada Ajit Singh Nagar', 'Sector 62 (Mohali)', '+91 172 502 1222', 30.6948, 76.7324, 'a1000000-0000-4000-8000-000000000003', 'Available', 4.8, '4.8 KM', ARRAY['Trauma', 'Cardiology', 'Orthopedics'], '/hospital-illustrations/fortis-illustration.png', 'AI-generated illustrative hospital visual (not an actual photograph)'),
  ('d1000000-0000-4000-8000-000000000004', 'HOSP-04', 'Max Hospital Mohali', 'Specialty', 'Phase 6, Near Civil Hospital', 'Phase 6 (Mohali)', '+91 172 665 2000', 30.7258, 76.7214, 'a1000000-0000-4000-8000-000000000004', 'Limited', 4.6, '5.4 KM', ARRAY['Cardiology', 'Critical Care'], '/hospital-illustrations/max-illustration.png', 'AI-generated illustrative hospital visual (not an actual photograph)')
ON CONFLICT (code) DO NOTHING;

-- 4. Officers (pre-seeded approved roster; new web applicants start as pending)
INSERT INTO public.officers (officer_id, name, badge_id, email, phone, rank, requested_role, agency_id, hospital_id, status, approval_status)
VALUES
  ('c1000000-0000-4000-8000-000000000001', 'Inspector Vikramjit Singh', 'CH-POL-1701', 'vikramjit.pol@sosync.gov.in', '+91 98765 00101', 'Inspector', 'police', 'b1000000-0000-4000-8000-000000000001', NULL, 'Busy', 'approved'),
  ('c1000000-0000-4000-8000-000000000002', 'Inspector Harpreet Kaur', 'CH-POL-3402', 'harpreet.pol@sosync.gov.in', '+91 98765 00102', 'Inspector', 'police', 'b1000000-0000-4000-8000-000000000002', NULL, 'Available', 'approved'),
  ('c1000000-0000-4000-8000-000000000003', 'DSP Karanvir Roy', 'CH-POL-HQ03', 'karanvir.hq@sosync.gov.in', '+91 98765 00103', 'DSP', 'police', 'b1000000-0000-4000-8000-000000000003', NULL, 'Available', 'approved'),
  ('c1000000-0000-4000-8000-000000000004', 'Rajesh Kumar', 'CH-AMB-101', 'rajesh.amb@sosync.gov.in', '+91 98765 43210', 'Paramedic Lead', 'responder', 'b1000000-0000-4000-8000-000000000006', NULL, 'Busy', 'approved')
ON CONFLICT (badge_id) DO NOTHING;

-- 5. HospitalAvailability
INSERT INTO public.hospital_availability (availability_id, hospital_id, bed_count, total_beds, icu_beds, doctors_on_duty, occupancy_pct, equipment)
VALUES
  ('e1000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000001', 24, 120, 8, 18, 80, ARRAY['Ventilators', 'CT Scanner', 'Trauma Bay']),
  ('e1000000-0000-4000-8000-000000000002', 'd1000000-0000-4000-8000-000000000002', 14, 90, 4, 12, 84, ARRAY['Cath Lab', 'Ventilators', 'Burn Unit']),
  ('e1000000-0000-4000-8000-000000000003', 'd1000000-0000-4000-8000-000000000003', 18, 80, 6, 15, 77, ARRAY['MRI', 'Trauma Bay', 'Cardiac ICU']),
  ('e1000000-0000-4000-8000-000000000004', 'd1000000-0000-4000-8000-000000000004', 6, 60, 2, 9, 90, ARRAY['Cardiac ICU', 'Defibrillators'])
ON CONFLICT (availability_id) DO NOTHING;


-- 6. Emergencies
INSERT INTO public.emergencies (emergency_id, code, location_id, assigned_agency_id, required_hospital_id, reporter_name, reporter_phone, type, priority, description, address, sector, latitude, longitude, status, assigned_ambulance_code, assigned_police_code, nearest_hospital_name, response_time, reported_at)
VALUES
  ('f1000000-0000-4000-8000-000000001001', 'EMG-1001', 'a1000000-0000-4000-8000-000000000005', 'b1000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000001', 'Suraj Verma', '+91 98123 45678', 'Road Accident', 'Critical', 'Two vehicle collision near Sector 22 main market light point. 2 injured individuals require trauma care.', 'Sector 22 Main Market Light Point', 'Sector 22', 30.7390, 76.7590, 'Responder On Route', 'Amb A-101', 'POL-17', 'PGIMER Chandigarh', '4.2 Min', NOW() - INTERVAL '25 minutes'),
  ('f1000000-0000-4000-8000-000000001002', 'EMG-1002', 'a1000000-0000-4000-8000-000000000006', 'b1000000-0000-4000-8000-000000000004', 'd1000000-0000-4000-8000-000000000003', 'Neha Gupta', '+91 98456 78901', 'Structure Fire', 'Critical', 'Electrical short circuit fire in commercial complex 2nd floor. Heavy smoke reported.', 'Sector 43 Commercial Complex', 'Sector 43', 30.7140, 76.7230, 'Responder On Route', 'Amb A-105', 'POL-34', 'Fortis Hospital Mohali', '5.8 Min', NOW() - INTERVAL '18 minutes'),
  ('f1000000-0000-4000-8000-000000001003', 'EMG-1003', 'a1000000-0000-4000-8000-000000000007', 'b1000000-0000-4000-8000-000000000006', 'd1000000-0000-4000-8000-000000000002', 'Dr. Ananya Goel', '+91 98765 11223', 'Cardiac Arrest', 'High', '68-year-old male experiencing sudden severe chest pain and breathlessness.', 'Sector 15 Market Corridor', 'Sector 15', 30.7460, 76.7960, 'Responder Arrived', 'Amb A-103', 'POL-17', 'GMCH Sector 32', '3.4 Min', NOW() - INTERVAL '10 minutes'),
  ('f1000000-0000-4000-8000-000000001004', 'EMG-1004', 'a1000000-0000-4000-8000-000000000002', 'b1000000-0000-4000-8000-000000000002', 'd1000000-0000-4000-8000-000000000002', 'Karan Singh', '+91 98321 65498', 'Crime / Threat', 'Medium', 'Public disturbance near market food plaza. Police patrol dispatched to settle situation.', 'Sector 35 Food Plaza', 'Sector 35', 30.7190, 76.7420, 'Resolved', NULL, 'POL-34', 'GMCH Sector 32', '4.0 Min', NOW() - INTERVAL '40 minutes')
ON CONFLICT (code) DO NOTHING;


-- 7. Ambulances
INSERT INTO public.ambulances (ambulance_id, code, hospital_id, agency_id, vehicle_number, type, status, driver_name, driver_phone, sector, destination, eta, latitude, longitude, assigned_officer_id, assigned_emergency_id)
VALUES
  ('a2000000-0000-4000-8000-000000000101', 'Amb A-101', 'd1000000-0000-4000-8000-000000000001', 'b1000000-0000-4000-8000-000000000006', 'CH-01-G-101', 'ICU Trauma Van', 'On Route', 'Rajesh Kumar', '+91 98765 43210', 'Sector 22', 'PGIMER Chandigarh', '5 Min', 30.7350, 76.7550, 'c1000000-0000-4000-8000-000000000004', 'f1000000-0000-4000-8000-000000001001'),
  ('a2000000-0000-4000-8000-000000000102', 'Amb A-102', 'd1000000-0000-4000-8000-000000000002', 'b1000000-0000-4000-8000-000000000006', 'CH-01-G-102', 'Basic Life Support', 'Available', 'Manpreet Singh', '+91 98765 43211', 'Sector 35', 'Standby Hub', '--', 30.7180, 76.7450, NULL, NULL),
  ('a2000000-0000-4000-8000-000000000103', 'Amb A-103', 'd1000000-0000-4000-8000-000000000002', 'b1000000-0000-4000-8000-000000000006', 'CH-01-G-103', 'Advanced Cardiac Unit', 'On Route', 'Sunil Dutt', '+91 98765 43212', 'Sector 15', 'GMCH Sector 32', '3 Min', 30.7480, 76.7650, NULL, 'f1000000-0000-4000-8000-000000001003'),
  ('a2000000-0000-4000-8000-000000000104', 'Amb A-104', 'd1000000-0000-4000-8000-000000000003', 'b1000000-0000-4000-8000-000000000006', 'CH-01-G-104', 'Neonatal Ambulance', 'Available', 'Amit Sharma', '+91 98765 43213', 'Sector 43', 'Standby Station', '--', 30.7200, 76.7280, NULL, NULL),
  ('a2000000-0000-4000-8000-000000000105', 'Amb A-105', 'd1000000-0000-4000-8000-000000000003', 'b1000000-0000-4000-8000-000000000006', 'CH-01-G-105', 'ICU Trauma Van', 'On Route', 'Gurpreet Singh', '+91 98765 43214', 'Sector 8', 'Fortis Mohali', '7 Min', 30.7520, 76.7880, NULL, 'f1000000-0000-4000-8000-000000001002')
ON CONFLICT (code) DO NOTHING;

-- 8. Responses & Routes
INSERT INTO public.responses (response_id, emergency_id, agency_id, officer_id, ambulance_id, location_id, status, notes)
VALUES
  ('a3000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000001001', 'b1000000-0000-4000-8000-000000000006', 'c1000000-0000-4000-8000-000000000004', 'a2000000-0000-4000-8000-000000000101', 'a1000000-0000-4000-8000-000000000005', 'On Route', 'ICU Trauma Van + POL-17 dispatched to Sector 22'),
  ('a3000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000001003', 'b1000000-0000-4000-8000-000000000006', NULL, 'a2000000-0000-4000-8000-000000000103', 'a1000000-0000-4000-8000-000000000007', 'Arrived', 'Cardiac unit arrived at Sector 15')
ON CONFLICT (response_id) DO NOTHING;

INSERT INTO public.routes (route_id, response_id, emergency_id, ambulance_id, start_latitude, start_longitude, end_latitude, end_longitude, distance_km, estimated_time, is_simulated)
VALUES
  ('a4000000-0000-4000-8000-000000000001', 'a3000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000001001', 'a2000000-0000-4000-8000-000000000101', 30.7350, 76.7550, 30.7390, 76.7590, 1.80, '5 Min', TRUE)
ON CONFLICT (route_id) DO NOTHING;

-- 9. StatusHistory & Notifications
INSERT INTO public.status_history (history_id, emergency_id, step, status, note)
VALUES
  ('a5000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000001001', 'Reported', 'Open', 'Incident reported by Suraj Verma'),
  ('a5000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000001001', 'Dispatcher Assigned', 'In Progress', 'Dispatcher assigned Amb A-101 & POL-17'),
  ('a5000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000001001', 'Responder On Route', 'Responder On Route', 'Amb A-101 en route via Sector 22 corridor')
ON CONFLICT (history_id) DO NOTHING;

INSERT INTO public.notifications (notification_id, emergency_id, target_role, message, type)
VALUES
  ('a6000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000001001', 'dispatcher', 'Amb A-101 dispatched to Sector 22 for Road Accident', 'info'),
  ('a6000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000001001', 'hospital', 'PGIMER Chandigarh readiness confirmed for incoming trauma patient', 'success'),
  ('a6000000-0000-4000-8000-000000000003', 'f1000000-0000-4000-8000-000000001002', 'dispatcher', 'Fire Unit FS-17 dispatched to Sector 43 commercial complex', 'warning')
ON CONFLICT (notification_id) DO NOTHING;
