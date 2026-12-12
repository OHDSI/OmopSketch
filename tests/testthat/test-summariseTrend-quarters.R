test_that("summariseTrend episode with interval = 'quarters' returns all calendar quarters", {
  skip_on_cran()

  expect_identical(
    validateIntervals("quarters"),
    list(interval = "month", unitInterval = 3)
  )

  cdm <- omopgenerics::cdmFromTables(
    tables = list(
      person = dplyr::tibble(
        person_id = 1:2L,
        gender_concept_id = c(8507L, 8532L),
        year_of_birth = c(1980L, 1985L),
        month_of_birth = 1L,
        day_of_birth = 1L,
        race_concept_id = 0L,
        ethnicity_concept_id = 0L
      ),
      observation_period = dplyr::tibble(
        observation_period_id = 1:2L,
        person_id = 1:2L,
        observation_period_start_date = as.Date(c("2020-01-01", "2020-05-01")),
        observation_period_end_date = as.Date(c("2021-12-31", "2020-08-31")),
        period_type_concept_id = 0L
      )
    ),
    cdmName = "test_quarters"
  ) |>
    copyCdm()

  res <- summariseTrend(
    cdm = cdm,
    episode = "observation_period",
    output = c("record", "person", "person-days"),
    interval = "quarters"
  )

  expected_quarters <- c(
    "2020-01-01 to 2020-03-31",
    "2020-04-01 to 2020-06-30",
    "2020-07-01 to 2020-09-30",
    "2020-10-01 to 2020-12-31",
    "2021-01-01 to 2021-03-31",
    "2021-04-01 to 2021-06-30",
    "2021-07-01 to 2021-09-30",
    "2021-10-01 to 2021-12-31"
  )

  start_counts <- res |>
    dplyr::filter(
      .data$variable_name == "Number of records: start_date",
      .data$estimate_name == "count"
    ) |>
    dplyr::arrange(.data$additional_level)
  expect_identical(start_counts$additional_level, expected_quarters)
  expect_identical(as.integer(start_counts$estimate_value), c(1L, 2L, 2L, 1L, 1L, 1L, 1L, 1L))

  end_counts <- res |>
    dplyr::filter(
      .data$variable_name == "Number of records: end_date",
      .data$estimate_name == "count"
    ) |>
    dplyr::arrange(.data$additional_level)
  expect_identical(end_counts$additional_level, expected_quarters)
  expect_identical(as.integer(end_counts$estimate_value), c(0L, 0L, 1L, 0L, 0L, 0L, 0L, 1L))

  pd_counts <- res |>
    dplyr::filter(
      .data$variable_name == "Person-days",
      .data$additional_level != "overall",
      .data$estimate_name == "count"
    ) |>
    dplyr::arrange(.data$additional_level)
  expect_identical(pd_counts$additional_level, expected_quarters)
  expect_identical(
    as.integer(pd_counts$estimate_value),
    c(91L, 152L, 154L, 92L, 90L, 91L, 92L, 92L)
  )

  overall_pd <- res |>
    dplyr::filter(
      .data$variable_name == "Person-days",
      .data$additional_level == "overall",
      .data$estimate_name == "count"
    ) |>
    dplyr::pull("estimate_value") |>
    as.integer()
  expect_identical(sum(as.integer(pd_counts$estimate_value)), overall_pd)

  dropCreatedTables(cdm = cdm)
})
