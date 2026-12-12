test_that("summariseOmopSnapshot reports observation_period record count", {
  skip_on_cran()

  cdm <- omopgenerics::cdmFromTables(
    tables = list(
      person = dplyr::tibble(
        person_id = 1:3L,
        gender_concept_id = c(8507L, 8532L, 8507L),
        year_of_birth = c(1980L, 1985L, 1990L),
        month_of_birth = 1L,
        day_of_birth = 1L,
        race_concept_id = 0L,
        ethnicity_concept_id = 0L
      ),
      observation_period = dplyr::tibble(
        observation_period_id = 1:5L,
        person_id = c(1L, 1L, 1L, 2L, 2L),
        observation_period_start_date = as.Date(c(
          "2010-01-01", "2012-01-01", "2014-01-01", "2010-06-01", "2015-01-01"
        )),
        observation_period_end_date = as.Date(c(
          "2011-01-01", "2013-01-01", "2015-01-01", "2012-06-01", "2016-01-01"
        )),
        period_type_concept_id = 0L
      ),
      vocabulary = dplyr::tibble(
        vocabulary_id = "None",
        vocabulary_name = "OMOP Standardized Vocabularies",
        vocabulary_reference = "OMOP",
        vocabulary_version = "v5.0",
        vocabulary_concept_id = 0L
      )
    ),
    cdmName = "test_snapshot_op"
  ) |>
    copyCdm()

  res <- suppressWarnings(summariseOmopSnapshot(cdm))

  person_count <- res |>
    dplyr::filter(
      .data$variable_name == "general",
      .data$estimate_name == "person_count"
    ) |>
    dplyr::pull("estimate_value")
  op_count <- res |>
    dplyr::filter(
      .data$variable_name == "observation_period",
      .data$estimate_name == "count"
    ) |>
    dplyr::pull("estimate_value")
  op_start <- res |>
    dplyr::filter(
      .data$variable_name == "observation_period",
      .data$estimate_name == "start_date"
    ) |>
    dplyr::pull("estimate_value")
  op_end <- res |>
    dplyr::filter(
      .data$variable_name == "observation_period",
      .data$estimate_name == "end_date"
    ) |>
    dplyr::pull("estimate_value")

  expect_identical(person_count, "3")
  expect_identical(op_count, "5")
  expect_identical(op_start, "2010-01-01")
  expect_identical(op_end, "2016-01-01")

  # Empty observation_period with non-empty person table
  cdm$observation_period <- cdm$observation_period |>
    dplyr::filter(.data$person_id == 0L) |>
    dplyr::compute(name = "observation_period", temporary = FALSE)

  res_empty <- suppressWarnings(summariseOmopSnapshot(cdm))

  empty_op_count <- res_empty |>
    dplyr::filter(
      .data$variable_name == "observation_period",
      .data$estimate_name == "count"
    ) |>
    dplyr::pull("estimate_value")
  empty_op_start <- res_empty |>
    dplyr::filter(
      .data$variable_name == "observation_period",
      .data$estimate_name == "start_date"
    ) |>
    dplyr::pull("estimate_value")
  empty_op_end <- res_empty |>
    dplyr::filter(
      .data$variable_name == "observation_period",
      .data$estimate_name == "end_date"
    ) |>
    dplyr::pull("estimate_value")

  expect_identical(empty_op_count, "0")
  expect_identical(empty_op_start, NA_character_)
  expect_identical(empty_op_end, NA_character_)

  dropCreatedTables(cdm = cdm)
})
