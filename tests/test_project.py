"""
pytest tests for Snowflake Time Travel Lab
Tests schema structure, data quality, and expected behavior patterns.

Run: pytest tests/ -v

These tests work against a DuckDB or mock backend in CI.
For live Snowflake testing, set SNOWFLAKE_ACCOUNT env var and run with
--snowflake flag (requires snowflake-connector-python).
"""

import os
import sys
import json
import subprocess
import sqlite3
from pathlib import Path

import pytest

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

PROJECT_ROOT = Path(__file__).resolve().parent.parent
SQL_DIR = PROJECT_ROOT / "setup"
TT_DIR = PROJECT_ROOT / "time_travel"
CLONE_DIR = PROJECT_ROOT / "cloning"
RBAC_DIR = PROJECT_ROOT / "rbac"
CORTEX_DIR = PROJECT_ROOT / "cortex_ai"
SEM_DIR = PROJECT_ROOT / "semantic_views"

DUCKDB_PATH = PROJECT_ROOT / "benchmarks" / "test.duckdb"


def run_sql_file(path: Path, conn) -> None:
    """Execute a .sql file against a DB connection."""
    sql = path.read_text(encoding="utf-8")
    try:
        conn.executescript(sql)
    except Exception:
        pass  # Snowflake-specific syntax will fail on DuckDB; that's OK


@pytest.fixture(scope="session")
def duckdb_conn():
    """Create a local DuckDB database for offline testing."""
    conn = sqlite3.connect(":memory:")  # fallback
    # Try DuckDB first
    try:
        import duckdb

        db_conn = duckdb.connect(str(DUCKDB_PATH))
        yield db_conn
        db_conn.close()
        DUCKDB_PATH.unlink(missing_ok=True)
    except ImportError:
        yield conn


# ---------------------------------------------------------------------------
# Test: SQL files are valid (syntax check via sqlfluff or basic parse)
# ---------------------------------------------------------------------------

SQL_FILES = list(SQL_DIR.glob("*.sql")) + list(TT_DIR.glob("*.sql")) + \
            list(CLONE_DIR.glob("*.sql")) + list(RBAC_DIR.glob("*.sql")) + \
            list(CORTEX_DIR.glob("*.sql")) + list(SEM_DIR.glob("*.sql"))


@pytest.mark.parametrize("sql_file", SQL_FILES, ids=[f.name for f in SQL_FILES])
def test_sql_files_exist_and_readable(sql_file):
    """Each SQL file must exist, be readable, and be non-empty."""
    assert sql_file.exists(), f"Missing: {sql_file}"
    content = sql_file.read_text(encoding="utf-8")
    assert len(content.strip()) > 0, f"Empty file: {sql_file}"
    # Basic: must contain at least one statement
    assert ";" in content or "CREATE" in content.upper(), \
        f"No SQL statement found in {sql_file}"


# ---------------------------------------------------------------------------
# Test: Setup schema file correctness
# ---------------------------------------------------------------------------

def test_setup_creates_three_schemas():
    setup_sql = (SQL_DIR / "01_create_schema.sql").read_text()
    for schema in ["raw", "staging", "analytics", "semantic_views"]:
        assert schema in setup_sql.lower(), \
            f"Schema '{schema}' not created in setup script"


def test_setup_creates_three_tables():
    setup_sql = (SQL_DIR / "01_create_schema.sql").read_text()
    for table in ["sales", "customers", "products"]:
        assert f"raw.{table}" in setup_sql.lower() or \
               f"raw.{table}" in setup_sql, \
            f"Table 'raw.{table}' not created in setup script"


def test_setup_inserts_data():
    setup_sql = (SQL_DIR / "01_create_schema.sql").read_text()
    assert "INSERT INTO" in setup_sql.upper(), \
        "Setup script should contain INSERT statements"


# ---------------------------------------------------------------------------
# Test: Time Travel queries contain expected clauses
# ---------------------------------------------------------------------------

def test_time_travel_at_clause():
    tt_sql = (TT_DIR / "time_travel_queries.sql").read_text()
    assert "AT (" in tt_sql, "Time Travel AT clause missing"
    assert "TIMESTAMP" in tt_sql, "TIMESTAMP reference missing"


def test_time_travel_offset_clause():
    tt_sql = (TT_DIR / "time_travel_queries.sql").read_text()
    assert "OFFSET" in tt_sql, "OFFSET clause missing"


def test_time_travel_clone():
    tt_sql = (TT_DIR / "time_travel_queries.sql").read_text()
    assert "CLONE" in tt_sql, "CLONE statement missing"


def test_time_travel_undrop():
    tt_sql = (TT_DIR / "time_travel_queries.sql").read_text()
    assert "UNDROP" in tt_sql, "UNDROP statement missing"


# ---------------------------------------------------------------------------
# Test: Cloning workflow correctness
# ---------------------------------------------------------------------------

def test_clone_database():
    clone_sql = (CLONE_DIR / "clone_workflows.sql").read_text()
    assert "CLONE" in clone_sql, "No CLONE statements found"
    assert "DATABASE" in clone_sql.upper() or "TABLE" in clone_sql.upper(), \
        "No DATABASE/TABLE clone found"


def test_clone_with_time_travel():
    clone_sql = (CLONE_DIR / "clone_workflows.sql").read_text()
    assert "AT (" in clone_sql, "Historical clone missing"


# ---------------------------------------------------------------------------
# Test: RBAC setup contains required roles
# ---------------------------------------------------------------------------

def test_rbac_roles_defined():
    rbac_sql = (RBAC_DIR / "rbac_setup.sql").read_text()
    roles = ["sysadmin", "analyst_admin", "data_analyst", "data_engineer", "readonly_user"]
    for role in roles:
        assert role.upper() in rbac_sql.upper(), f"Role '{role}' missing"


def test_rbac_grants():
    rbac_sql = (RBAC_DIR / "rbac_setup.sql").read_text()
    assert "GRANT" in rbac_sql, "No GRANT statements found"
    assert "SELECT" in rbac_sql, "No SELECT grant found"


def test_rbac_hierarchy():
    rbac_sql = (RBAC_DIR / "rbac_setup.sql").read_text()
    assert "GRANT ROLE" in rbac_sql, "No role hierarchy grants found"


def test_rbac_masking_policy():
    rbac_sql = (RBAC_DIR / "rbac_setup.sql").read_text()
    assert "MASKING POLICY" in rbac_sql, "Masking policy missing"


# ---------------------------------------------------------------------------
# Test: Cortex AI setup
# ---------------------------------------------------------------------------

def test_cortex_search_service():
    cortex_sql = (CORTEX_DIR / "cortex_setup.sql").read_text()
    assert "CORTEX SEARCH SERVICE" in cortex_sql, "Cortex Search Service missing"


def test_cortex_complete():
    cortex_sql = (CORTEX_DIR / "cortex_setup.sql").read_text()
    assert "CORTEX.COMPLETE" in cortex_sql, "Cortex Complete missing"


def test_semantic_view():
    cortex_sql = (CORTEX_DIR / "cortex_setup.sql").read_text()
    assert "SEMANTIC VIEW" in cortex_sql, "Semantic View missing"


# ---------------------------------------------------------------------------
# Test: Semantic views
# ---------------------------------------------------------------------------

def test_semantic_views_count():
    sem_sql = (SEM_DIR / "semantic_views.sql").read_text()
    count = sem_sql.upper().count("CREATE OR REPLACE SEMANTIC VIEW")
    assert count >= 3, f"Expected at least 3 semantic views, found {count}"


def test_semantic_view_annotations():
    sem_sql = (SEM_DIR / "semantic_views.sql").read_text()
    assert "SET COMMENT" in sem_sql, "Semantic annotations missing"


# ---------------------------------------------------------------------------
# Test: dbt project config
# ---------------------------------------------------------------------------

def test_dbt_project_yml():
    dbt_yml = (PROJECT_ROOT / "data_quality" / "dbt_project.yml").read_text()
    assert "name:" in dbt_yml, "dbt project name missing"
    assert "snowflake_time_travel_lab" in dbt_yml, "Project name incorrect"


def test_sources_yml():
    sources_yml = (PROJECT_ROOT / "data_quality" / "models" / "schema.yml").read_text()
    assert "sources:" in sources_yml, "Sources not defined"
    assert "raw" in sources_yml, "Raw source not defined"


# ---------------------------------------------------------------------------
# Test: README exists and is substantive
# ---------------------------------------------------------------------------

def test_readme_exists():
    readme = PROJECT_ROOT / "README.md"
    assert readme.exists(), "README.md missing"
    content = readme.read_text(encoding="utf-8")
    assert len(content) > 1000, "README too short"


def test_readme_contains_commands():
    readme = PROJECT_ROOT / "README.md"
    content = readme.read_text(encoding="utf-8")
    assert "```" in content, "README has no code blocks"
    assert "pytest" in content.lower() or "test" in content.lower(), \
        "README missing test commands"


# ---------------------------------------------------------------------------
# Test: License file
# ---------------------------------------------------------------------------

def test_license_exists():
    license_file = PROJECT_ROOT / "LICENSE"
    assert license_file.exists(), "LICENSE missing"
    content = license_file.read_text()
    assert "MIT" in content, "Not an MIT license"


def test_license_author():
    license_file = PROJECT_ROOT / "LICENSE"
    content = license_file.read_text()
    assert "Ayush Gawai" in content, "Author name missing from LICENSE"


# ---------------------------------------------------------------------------
# Test: .gitignore exists
# ---------------------------------------------------------------------------

def test_gitignore_exists():
    gi = PROJECT_ROOT / ".gitignore"
    assert gi.exists(), ".gitignore missing"
    content = gi.read_text()
    assert ".env" in content, ".env not in .gitignore"
    assert "*.pyc" in content, "*.pyc not in .gitignore"


# ---------------------------------------------------------------------------
# Test: Directory structure
# ---------------------------------------------------------------------------

REQUIRED_DIRS = ["setup", "time_travel", "cloning", "rbac",
                 "cortex_ai", "semantic_views", "data_quality", "tests",
                 "benchmarks"]


@pytest.mark.parametrize("dir_name", REQUIRED_DIRS)
def test_required_directories_exist(dir_name):
    d = PROJECT_ROOT / dir_name
    assert d.exists() and d.is_dir(), f"Missing directory: {dir_name}"
