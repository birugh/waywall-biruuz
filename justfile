# Run all tests: Lua smoke test + F3 listener Python tests.
test: test-lua test-python

# Run only the Lua smoke test.
test-lua:
    luajit tests/run.lua

# Run only the F3 listener Python tests.
test-python:
    python3 -m unittest discover -s tests -p "test_*.py"
