/* =====================================================================
   02_seed.sql  -  Sample data for VetClinic
   Edge cases included:
     - Pet 7 (Max) is inactive; Vet 5 is inactive
     - Visit 10 is Cancelled (has no treatments)
     - Invoices 7 and 8 are unpaid (overdue)
     - Visit 9 is Completed but NOT yet invoiced (used in 03_logic demo)
     - Owner 10 has no pets
   ===================================================================== */

USE VetClinic;
GO

/* ---------- Owners (10) ---------- */
INSERT INTO dbo.Owners (FirstName, LastName, Email, Phone) VALUES
(N'Arben',  N'Krasniqi', N'arben.krasniqi@example.com', N'+383 44 100 001'),
(N'Drita',  N'Berisha',  N'drita.berisha@example.com',  N'+383 44 100 002'),
(N'Besnik', N'Gashi',    N'besnik.gashi@example.com',   N'+383 44 100 003'),
(N'Lirie',  N'Hoxha',    N'lirie.hoxha@example.com',    N'+383 44 100 004'),
(N'Fatmir', N'Morina',   N'fatmir.morina@example.com',  N'+383 44 100 005'),
(N'Vjosa',  N'Shala',    N'vjosa.shala@example.com',    N'+383 44 100 006'),
(N'Agim',   N'Rexhepi',  N'agim.rexhepi@example.com',   N'+383 44 100 007'),
(N'Blerta', N'Kelmendi', N'blerta.kelmendi@example.com',N'+383 44 100 008'),
(N'Ilir',   N'Bytyqi',   N'ilir.bytyqi@example.com',    N'+383 44 100 009'),
(N'Teuta',  N'Mustafa',  N'teuta.mustafa@example.com',  N'+383 44 100 010');
GO

/* ---------- Species (5, lookup) ---------- */
INSERT INTO dbo.Species (Name) VALUES
(N'Dog'), (N'Cat'), (N'Bird'), (N'Rabbit'), (N'Hamster');
GO

/* ---------- Pets (10) ---------- */
INSERT INTO dbo.Pets (OwnerId, SpeciesId, Name, Breed, BirthDate, Sex, IsActive) VALUES
(1, 1, N'Rex',   N'Labrador',          '2019-03-12', 'M', 1),
(1, 2, N'Mici',  N'Domestic Shorthair','2020-06-01', 'F', 1),
(2, 1, N'Luna',  N'Husky',             '2021-09-20', 'F', 1),
(3, 2, N'Tom',   N'Persian',           '2018-01-15', 'M', 1),
(4, 3, N'Kiki',  N'Canary',            '2022-04-10', 'F', 1),
(5, 4, N'Bunny', N'Dwarf rabbit',      '2023-02-02', 'F', 1),
(6, 1, N'Max',   N'German Shepherd',   '2017-11-30', 'M', 0),
(7, 2, N'Nala',  N'Siamese',           '2021-05-05', 'F', 1),
(8, 5, N'Hammy', N'Syrian hamster',    '2024-01-10', 'M', 1),
(9, 1, N'Bella', N'Beagle',            '2020-08-18', 'F', 1);
GO

/* ---------- Vets (5) ---------- */
INSERT INTO dbo.Vets (FirstName, LastName, Email, Specialization, IsActive) VALUES
(N'Arta',   N'Zeka',    N'arta.zeka@vetclinic.example',    N'General practice', 1),
(N'Dren',   N'Hasani',  N'dren.hasani@vetclinic.example',  N'Surgery',          1),
(N'Mimoza', N'Gjoka',   N'mimoza.gjoka@vetclinic.example', N'Dermatology',      1),
(N'Valon',  N'Krasniqi',N'valon.krasniqi@vetclinic.example',N'Exotic animals',  1),
(N'Naim',   N'Salihu',  N'naim.salihu@vetclinic.example',  N'General practice', 0);
GO

/* ---------- Treatment categories (5, lookup) ---------- */
INSERT INTO dbo.TreatmentCategories (Name) VALUES
(N'Checkup'), (N'Vaccination'), (N'Surgery'), (N'Laboratory'), (N'Dental');
GO

/* ---------- Treatments (10) ---------- */
INSERT INTO dbo.Treatments (CategoryId, Name, Price) VALUES
(1, N'General checkup',      15.00),
(2, N'Rabies vaccine',       20.00),
(2, N'Combo vaccine',        25.00),
(3, N'Neutering',           120.00),
(3, N'Wound suturing',       80.00),
(4, N'Blood test',           35.00),
(4, N'X-ray',                45.00),
(5, N'Teeth cleaning',       60.00),
(1, N'Deworming',            10.00),
(4, N'Skin allergy test',    50.00);
GO

/* ---------- Visits (12) ---------- */
INSERT INTO dbo.Visits (PetId, VetId, VisitDate, Reason, Status) VALUES
(1,  1, '2026-10-05T09:00:00', N'Annual checkup',     'Completed'),  -- 1
(1,  1, '2026-10-05T09:30:00', N'Rabies vaccination', 'Completed'),  -- 2
(2,  1, '2026-10-06T10:00:00', N'Vaccination',        'Completed'),  -- 3
(3,  2, '2026-10-10T11:00:00', N'Neutering',          'Completed'),  -- 4
(4,  3, '2026-10-12T14:00:00', N'Skin itching',       'Completed'),  -- 5
(5,  4, '2026-10-15T09:00:00', N'Wing injury',        'Completed'),  -- 6
(6,  4, '2026-11-02T10:30:00', N'Teeth check',        'Completed'),  -- 7
(8,  1, '2026-11-05T12:00:00', N'Blood test',         'Completed'),  -- 8
(10, 2, '2026-11-20T13:00:00', N'Wound on leg',       'Completed'),  -- 9
(9,  4, '2026-11-25T15:00:00', N'Routine checkup',    'Cancelled'),  -- 10
(3,  1, '2026-12-20T09:00:00', N'Follow-up',          'Scheduled'),  -- 11
(2,  3, '2027-01-10T10:00:00', N'Allergy test',       'Scheduled');  -- 12
GO

/* ---------- VisitTreatments (junction) ---------- */
INSERT INTO dbo.VisitTreatments (VisitId, TreatmentId, Quantity, UnitPrice) VALUES
(1, 1, 1,  15.00),
(2, 2, 1,  20.00),
(3, 3, 1,  25.00),
(3, 9, 1,  10.00),
(4, 4, 1, 120.00),
(4, 6, 1,  35.00),
(5, 10,1,  50.00),
(5, 1, 1,  15.00),
(6, 5, 1,  80.00),
(7, 8, 1,  60.00),
(8, 6, 1,  35.00),
(8, 7, 1,  45.00),
(9, 5, 1,  80.00),
(9, 7, 1,  45.00);
GO

/* ---------- Invoices (8) - visit 9 intentionally left without invoice ---------- */
INSERT INTO dbo.Invoices (VisitId, IssuedDate, TotalAmount, IsPaid) VALUES
(1, '2026-10-05',  15.00, 1),
(2, '2026-10-05',  20.00, 1),
(3, '2026-10-06',  35.00, 1),
(4, '2026-10-10', 155.00, 1),
(5, '2026-10-12',  65.00, 1),
(6, '2026-10-15',  80.00, 1),
(7, '2026-11-02',  60.00, 0),
(8, '2026-11-05',  80.00, 0);
GO

PRINT 'Seed data inserted successfully.';
GO
