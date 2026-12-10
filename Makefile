RSCRIPT = Rscript

.PHONY: examples example-workflow check test clean

examples:
	python data-raw/prepare_example_data.py

example-workflow:
	$(RSCRIPT) scripts/run_example_workflow.R lepto

test:
	$(RSCRIPT) -e "for (f in list.files('R', pattern='[.]R$$', full.names=TRUE)) source(f); testthat::test_dir('tests/testthat', reporter='summary')"

check:
	$(RSCRIPT) -e "devtools::check(document = FALSE)"

clean:
	@if exist "precipEpiFit.Rcheck" rmdir /s /q "precipEpiFit.Rcheck"
	@if exist "outputs" rmdir /s /q "outputs"
