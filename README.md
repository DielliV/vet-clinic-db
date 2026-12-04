# Veterinary Clinic Database

**Author:** Diell Veseli  
**Course:** Software Engineering, Cacttus Education 2026–2027 · Final Project – Phase 1

## About

This project is the database for a small veterinary clinic. It stores pet owners and their pets, the vets, the visits, the treatments given in each visit and the invoices. Phase 1 covers the project definition (requirements, user stories, use cases) and the SQL Server database design.

## How to run

Requirements: SQL Server (any recent version) and SSMS or Azure Data Studio, on an empty server.

Run the scripts in this order, each one completely, without errors:

1. `db/01\_schema.sql`: drops and creates the `VetClinic` database, all tables and constraints (can be run again)
2. `db/02\_seed.sql`: inserts the sample data
3. `db/03\_logic.sql`: creates the views and procedures, runs the 5 report queries and the EXEC demos (one demo is expected to fail on purpose)

## Documentation

The full Phase 1 document (requirements, ERD, data dictionary, normalization) is in `docs/`.

