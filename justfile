# Validate config files against modules/config_schema.lua.
lint:
    luajit scripts/lint-config.lua

# Run all checks: config lint + Lua smoke test + F3 listener Python tests.
test: lint test-lua test-python

# Run only the Lua smoke test.
test-lua:
    luajit tests/run.lua

# Run only the F3 listener Python tests.
test-python:
    python3 -m unittest discover -s tests -p "test_*.py"
