# DBMS Practical Assignment

**Name:** Shanvi Priya Verma

**Roll Number:** 11334
**Database platform:** PostgreSQL 17

Exactly two practicals are attempted in each unit, as required by the assignment:

| Unit | Questions | Practical |
|---|---|---|
| 1 | 1.1, 1.2 | University database blueprint; clinic database design |
| 2 | 2.1, 2.2 | Campus placement ER model; examination keys and constraints |
| 3 | 3.1, 3.2 | Academic DDL/DML; retail analytics |
| 4 | 4.1, 4.2 | Functional dependencies and keys; normalization |
| 5 | 5.1, 5.2 | Payroll function/procedure; product audit trigger and roles |

## Run in VS Code

1. Open this folder in VS Code. On this workstation PostgreSQL 17 is installed under `%LOCALAPPDATA%\DBMS-Practical\PostgreSQL17`, with its data under `%LOCALAPPDATA%\DBMS-Practical\pgdata`. The server is local-only (`127.0.0.1:5432`); its password is kept in the user's PostgreSQL password file, not in this repository.
2. To start the local server after a restart, run this in the VS Code PowerShell terminal:

   ```powershell
   $pgBin = "$env:LOCALAPPDATA\DBMS-Practical\PostgreSQL17\pgsql\bin"
   & "$pgBin\pg_ctl.exe" -D "$env:LOCALAPPDATA\DBMS-Practical\pgdata" -l "$env:LOCALAPPDATA\DBMS-Practical\postgresql.log" -o "-h 127.0.0.1 -p 5432" start
   ```

3. Create the practice database once from the terminal:

   ```powershell
   & "$pgBin\createdb.exe" -h 127.0.0.1 -U postgres dbms_practical
   ```

4. From the repository root, run a script in the VS Code integrated terminal:

   ```powershell
   & "$pgBin\psql.exe" -h 127.0.0.1 -U postgres -d dbms_practical -v ON_ERROR_STOP=1 -f "DBMS-Practical-Shanvi-Priya-Verma-11334/Unit_1/Unit_1_Q1_1.sql"
   ```

5. Repeat for the other nine `.sql` files. Each script creates its own schema, so the practicals can be run independently and rerun. Scripts that create roles or execute `SET ROLE` require a PostgreSQL administrator connection.
6. Text execution logs are in `outputs/`. They are generated from PostgreSQL 17 after running the scripts.

The scripts use only their own `dbms_u*_q*` schemas. The trigger practical creates three `NOLOGIN` roles and grants only the permissions needed for its demonstration. No database password is stored in this repository.
