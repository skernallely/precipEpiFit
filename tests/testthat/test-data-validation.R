test_that("case and precipitation validation standardize columns", {
  cases <- data.frame(when = c("2020-01-01", "2020-02-01"), n = c(1, 2))
  precip <- data.frame(when = c("2020-01-01", "2020-02-01"), rain = c(10, 20))

  vc <- validate_case_data(cases, "when", "n")
  vp <- validate_precip_data(precip, "when", "rain")

  expect_true(inherits(vc$date, "Date"))
  expect_equal(vc$cases, c(1, 2))
  expect_true(inherits(vp$date, "Date"))
  expect_equal(vp$precipitation, c(10, 20))
})
