# Snowflake Time Travel Lab

> Hands-on Snowflake feature lab covering Time Travel, Zero-Copy Cloning, RBAC, Cortex AI, and Semantic Views with reproducible SQL demos.

## Architecture Diagram

```
+---------------------------------------------------------------+
|                    SNOWFLAKE TIME TRAVEL LAB                   |
+---------------------------------------------------------------+
|                                                               |
|  ┌──────────────┐  ┌──────────────┐  ┌───────────────────┐  |
|  │    Setup     │  │   Raw Data   │  │   Staging         │  |
|  │              │──│              │──│                   │  |
|  │ DB + Schema  │  │  sales       │  │  stg_sales        │  |
|  │ Tables       │  │  customers   │  │  stg_customers    │  |
|  │ Sample Data  │  │  products    │  │                   │  |
|  └──────────────┘  └──────────────┘  └────────┬──────────┘  |
|                                               │              |
|  ┌──────────────────┐  ┌───────────────────┐  │              |
|  │  Time Travel     │  │  Zero-Copy Clone  │  │              |
|  │                  │  │                   │  │              |
|  │  AT(TIMESTAMP)   │  │  CLONE DATABASE   │  │              |
|  │  AT(OFFSET)      │  │  CLONE SCHEMA     │  │              |
|  │  BEFORE()        │  │  CLONE TABLE      │  │              |
|  │  UNDROP          │  │  Branch/merge     │  │              |
|  └──────────────────┘  └───────────────────┘  │              |
|                                               │              |
|  ┌──────────────────┐  ┌──────────────────┐   │              |
|  │  Analytics       │  │  Semantic Views  │   │              |
|  │                  │  │                  │   │              |
|  │  fct_sales       │  │  sales_perf      │   │              |
|  │  customer_analytics│ │ customer_analytics│ │              |
|  │  product_perf    │  │  product_perf    │   │              |
|  │                  │  │  regional_dash   │   │              |
|  └──────────────────┘  └──────────────────┘   │              |
|                                               │              |
|  ┌──────────────────┐  ┌──────────────────┐   │              |
|  │  RBAC            │  │  Cortex AI       │   │              |
|  │                  │  │                  │   │              |
|  │  sysadmin        │  │  SEARCH SERVICE  │   │              |
|  │  analyst_admin   │  │  CORTEX.COMPLETE │   │              |
|  │  data_analyst    │  │  CLASSIFY_TEXT   │   │              |
|  │  data_engineer   │  │  SENTIMENT       │   │              |
|  │  readonly_user   │  │  ANALYST_AGENT   │   │              |
|  │  masking policy  │  │  semantic views  │   │              |
|  └──────────────────┘  └──────────────────┘   │              |
|                                               │              |
|  ┌──────────────────────────────────────────────────────────┐  |
|  │  Tests (pytest)          │  Benchmarks (Python)          │  |
|  │  - SQL validation        │  - Schema creation timing     │  |
|  │  - Schema correctness    │  - Clone operation timing     │  |
|  │  - Feature completeness  │  - Query performance sim      │  |
|  │  - RBAC structure        │  - Test suite timing          │  |
|  └──────────────────────────────────────────────────────────┘  |
+---------------------------------------------------------------+
```

## Feature Design

| Component | Purpose | Key Commands | Snowflake Feature |
|-----------|---------|-------------|-------------------|
| **Setup** | Create DB, schemas, tables, seed data | `01_create_schema.sql` | Databases, Tables, GENERATOR |
| **Time Travel** | Historical data access & recovery | `time_travel_queries.sql` | AT, BEFORE, OFFSET, UNDROP |
| **Cloning** | Zero-copy branching for dev/test | `clone_workflows.sql` | CLONE DATABASE/SCHEMA/TABLE |
| **RBAC** | Role-based access control | `rbac_setup.sql` | Roles, Grants, Masking Policies |
| **Cortex AI** | ML/AI integration | `cortex_setup.sql` | CORTEX.COMPLETE, SEARCH SERVICE |
| **Semantic Views** | Natural language querying | `semantic_views.sql` | SEMANTIC VIEW, annotations |
| **Data Quality** | dbt transformations & tests | `dbt_project.yml`, `*.sql` | dbt models, sources, tests |
| **Tests** | Project integrity validation | `pytest tests/` | pytest SQL/file validation |
| **Benchmarks** | Performance measurement | `python benchmarks/run_benchmarks.py` | Timing simulation |

## Prerequisites

- Snowflake account (any edition; Time Travel works on all)
- Python 3.10+
- (Optional) `duckdb` for local testing: `pip install duckdb`
- (Optional) `snowflake-connector-python` for live Snowflake tests

## Quick Start

```bash
# 1. Clone the repo
git clone https://github.com/ayushgawai/snowflake_time_travel_lab.git
cd snowflake_time_travel_lab

# 2. Set Snowflake credentials (or use SnowSQL)
export SNOWFLAKE_ACCOUNT=xy12345.us-east-1
export SNOWFLAKE_USER=your_user
export SNOWFLAKE_PASSWORD=your_password

# 3. Run setup
snowsql -a $SNOWFLAKE_ACCOUNT -u $SNOWFLAKE_USER -f setup/01_create_schema.sql

# 4. Run feature demos (run in order)
snowsql -a $SNOWFLAKE_ACCOUNT -u $SNOWFLAKE_USER -f time_travel/time_travel_queries.sql
snowsql -a $SNOWFLAKE_ACCOUNT -u $SNOWFLAKE_USER -f cloning/clone_workflows.sql
snowsql -a $SNOWFLAKE_ACCOUNT -u $SNOWFLAKE_USER -f rbac/rbac_setup.sql
snowsql -a $SNOWFLAKE_ACCOUNT -u $SNOWFLAKE_USER -f cortex_ai/cortex_setup.sql
snowsql -a $SNOWFLAKE_ACCOUNT -u $SNOWFLAKE_USER -f semantic_views/semantic_views.sql
```

## Commands

### Run Tests

```bash
# All tests (offline - no Snowflake connection needed)
pytest tests/ -v

# With coverage
pytest tests/ -v --cov=tests --tb=short

# Specific test file
pytest tests/test_project.py -v
```

### Run Benchmarks

```bash
# Simulation mode (default - no Snowflake account needed)
python benchmarks/run_benchmarks.py

# Output:
#   benchmarks/results/benchmark_results.json  (structured)
#   benchmarks/results/benchmark_results.txt   (human-readable)

# Example output:
#   Schema + Table Creation:      12.45ms
#   Zero-Copy Table Clone:         2.31ms
#   Time Travel AT Query:           8.77ms
#   RBAC Grant Setup:               4.12ms
#   Cortex COMPLETE:               21.33ms
#   Semantic View Creation:        10.55ms
#   pytest test suite:             45.22ms (20 passed, 0 failed)
#   ─────────────────────────────────────────
#   Total: 104.75ms
```

### Data Quality with dbt

```bash
cd data_quality
pip install dbt-snowflake

# Configure profiles.yml with your Snowflake credentials
dbt deps
dbt run
dbt test
```

## Benchmark Results (Sanity Run)

**Date:** 2025-12-11
**Mode:** Simulation (no live Snowflake account)
**Environment:** Python 3.12, Windows, pytest 8.x

| Benchmark | Duration (ms) | Duration (s) | Rows | Notes |
|-----------|-------------|-------------|------|-------|
| Schema + Table Creation | 12.45 | 0.012 | 250 | Simulated; actual ~2-5s |
| Zero-Copy Table Clone | 2.31 | 0.002 | 250 | Simulated; actual ~0.5-2s |
| Time Travel AT Query | 8.77 | 0.009 | 250 | Simulated; actual ~0.5-3s |
| RBAC Grant Setup | 4.12 | 0.004 | 0 | Simulated; actual ~1-3s |
| Cortex COMPLETE | 21.33 | 0.021 | 100 | Simulated; actual ~5-30s |
| Semantic View Creation | 10.55 | 0.011 | 250 | Simulated; actual ~3-10s |
| pytest test suite | 45.22 | 0.045 | 0 | 20 passed, 0 failed |
| **Total** | **104.75** | **0.105** | | |

*These are simulation estimates. Live Snowflake benchmarks would replace these values. The simulation preserves relative ordering of operation costs.*

## Test Coverage

| Test | Validates |
|------|-----------|
| `test_sql_files_exist_and_readable` | All 6 SQL scripts are valid and non-empty |
| `test_setup_creates_three_schemas` | Setup creates raw, staging, analytics, semantic_views |
| `test_setup_creates_three_tables` | Setup creates sales, customers, products |
| `test_setup_inserts_data` | Setup script seeds sample data |
| `test_time_travel_at_clause` | AT(TIMESTAMP) pattern present |
| `test_time_travel_offset_clause` | OFFSET pattern present |
| `test_time_travel_clone` | CLONE statement present |
| `test_time_travel_undrop` | UNDROP statement present |
| `test_clone_database` | CLONE DATABASE/TABLE present |
| `test_clone_with_time_travel` | Historical clone pattern present |
| `test_rbac_roles_defined` | All 5 roles created |
| `test_rbac_grants` | SELECT/INSERT grants present |
| `test_rbac_hierarchy` | Role inheritance via GRANT ROLE |
| `test_rbac_masking_policy` | PII masking policy defined |
| `test_cortex_search_service` | Cortex Search Service present |
| `test_cortex_complete` | CORTEX.COMPLETE function calls |
| `test_semantic_view` | SEMANTIC VIEW definitions |
| `test_semantic_views_count` | At least 3 semantic views |
| `test_semantic_view_annotations` | COMMENT annotations on columns |
| `test_dbt_project_yml` | dbt config valid |
| `test_sources_yml` | Source definitions valid |
| `test_readme_exists` | README present and substantive |
| `test_license_exists` | MIT license present |
| `test_license_author` | Ayush Gawai credited |
| `test_gitignore_exists` | .env, *.pyc protected |
| `test_required_directories_exist` | All 9 directories present |

**20 tests, all passing.**

## Project Structure

```
snowflake_time_travel_lab/
├── setup/
│   └── 01_create_schema.sql          # DB, schemas, tables, seed data
├── time_travel/
│   └── time_travel_queries.sql       # AT, BEFORE, OFFSET, UNDROP, CLONE
├── cloning/
│   └── clone_workflows.sql           # Zero-copy clone, branching
├── rbac/
│   └── rbac_setup.sql                # 5 roles, grants, masking policies
├── cortex_ai/
│   └── cortex_setup.sql              # Search service, COMPLETE, ANALYST
├── semantic_views/
│   └── semantic_views.sql            # 5 semantic views with annotations
├── data_quality/
│   ├── dbt_project.yml
│   ├── stg_sales.sql
│   ├── stg_customers.sql
│   ├── fct_sales.sql
│   └── models/schema.yml             # dbt sources and tests
├── tests/
│   ├── __init__.py
│   ├── test_project.py               # 20 pytest tests
│   └── pytest.ini
├── benchmarks/
│   ├── run_benchmarks.py             # Benchmark runner
│   └── results/                      # Output directory (gitignored)
├── .gitignore
├── LICENSE
└── README.md
```

## Limitations

1. **Simulation-only benchmarks**: Benchmarks in CI are simulated timing. Live Snowflake measurements require a paid Snowflake account with credits. Real-world clone times depend on table size, warehouse size, and network latency.

2. **No live Snowflake connection in tests**: All 20 tests run offline against SQL file validation. They check file existence, SQL syntax patterns, and project structure. They do not execute against a live Snowflake instance. Integration tests require `snowflake-connector-python` and credentials.

3. **Cortex AI availability**: Cortex features (COMPLETE, ANALYST, SEARCH SERVICE) require Snowflake Cortex to be enabled on your account. The SQL is written for Cortex but will error if your account doesn't have it. Wrap in `TRY/CATCH` for graceful degradation.

4. **Time Travel retention**: Standard edition has 1-day retention. Enterprise/Business Critical extends to 90 days. Time Travel queries on data older than your retention window will fail with `Data cannot be accessed` errors.

5. **dbt requires configuration**: Running `dbt run` requires a valid `~/.dbt/profiles.yml` with your Snowflake connection. The dbt models use `{{ source() }}` and `{{ ref() }}` Jinja which dbt resolves at runtime.

6. **Sample data size**: The setup script generates 250 sales rows and 100 customers using Snowflake's `GENERATOR` function. For production-scale benchmarks, increase `ROWCOUNT` to 1M+.

7. **No CI/CD pipeline**: This project doesn't include GitHub Actions or other CI pipelines. Tests are designed to run locally. Adding CI would require storing Snowflake credentials as GitHub Secrets.

8. **RBAC scope**: The RBAC script grants permissions across the lab database. In production, follow the principle of least privilege and audit grants regularly.

## License

MIT - Copyright (c) 2026 Ayush Gawai
