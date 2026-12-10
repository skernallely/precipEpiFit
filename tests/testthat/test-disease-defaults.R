test_that("supported diseases have defaults", {
  expect_equal(list_supported_diseases(), c("influenza", "lepto", "measles"))
  for (disease in list_supported_diseases()) {
    defaults <- get_disease_defaults(disease)
    expect_true(is.list(defaults))
    expect_true("parameters" %in% names(defaults))
    expect_true(nrow(defaults$parameters) > 0)
  }
})
