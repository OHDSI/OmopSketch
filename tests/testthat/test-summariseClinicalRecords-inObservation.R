test_that("summariseClinicalRecords handles inverted dates without misclassifying or duplicating rows", {
  skip_on_cran()

  cdm <- omopgenerics::cdmFromTables(
    tables = list(
      person = dplyr::tibble(
        person_id = 1:2L,
        gender_concept_id = c(8532L, 8507L),
        year_of_birth = c(1980L, 1985L),
        month_of_birth = 1L,
        day_of_birth = 1L,
        race_concept_id = 0L,
        ethnicity_concept_id = 0L
      ),
      observation_period = dplyr::tibble(
        observation_period_id = 1:3L,
        person_id = c(1L, 1L, 2L),
        observation_period_start_date = as.Date(c("2010-01-01", "2015-01-01", "2010-01-01")),
        observation_period_end_date = as.Date(c("2012-12-31", "2017-12-31", "2012-12-31")),
        period_type_concept_id = 0L
      ),
      drug_exposure = dplyr::tibble(
        drug_exposure_id = 1:4L,
        person_id = c(1L, 1L, 1L, 1L),
        drug_concept_id = 0L,
        drug_exposure_start_date = as.Date(c(
          "2011-06-01", "2020-01-01", "2016-06-01", "2016-06-10"
        )),
        drug_exposure_end_date = as.Date(c(
          "2011-06-10", "2005-01-01", "2011-06-01", "2016-06-01"
        )),
        drug_type_concept_id = 0L,
        drug_source_concept_id = 0L
      ),
      condition_occurrence = dplyr::tibble(
        condition_occurrence_id = 1L,
        person_id = 2L,
        condition_concept_id = 0L,
        condition_start_date = as.Date("2020-01-01"),
        condition_end_date = as.Date("2005-01-01"),
        condition_type_concept_id = 0L,
        condition_source_concept_id = 0L
      )
    ),
    cdmName = "test_cr_in_obs"
  ) |>
    copyCdm()

  res_drug <- summariseClinicalRecords(
    cdm = cdm,
    omopTableName = "drug_exposure",
    recordsPerPerson = NULL,
    conceptSummary = FALSE,
    missingData = FALSE,
    quality = TRUE
  )

  drug_n <- res_drug |>
    dplyr::filter(.data$variable_name == "Number records", .data$estimate_name == "count") |>
    dplyr::pull("estimate_value")
  expect_identical(drug_n, "4")

  drug_in_obs <- res_drug |>
    dplyr::filter(.data$variable_name == "In observation", .data$estimate_name == "count") |>
    dplyr::arrange(.data$variable_level)
  expect_identical(drug_in_obs$variable_level, c("No", "Yes"))
  expect_identical(drug_in_obs$estimate_value, c("2", "2"))

  drug_ebs <- res_drug |>
    dplyr::filter(
      .data$variable_name == "End date before start date",
      .data$estimate_name == "count"
    ) |>
    dplyr::pull("estimate_value")
  expect_identical(drug_ebs, "3")

  # Single observation period: inverted dates outside the period must be No
  res_cond <- summariseClinicalRecords(
    cdm = cdm,
    omopTableName = "condition_occurrence",
    recordsPerPerson = NULL,
    conceptSummary = FALSE,
    missingData = FALSE,
    quality = TRUE
  )

  cond_in_obs <- res_cond |>
    dplyr::filter(.data$variable_name == "In observation", .data$estimate_name == "count")
  expect_identical(cond_in_obs$variable_level, "No")
  expect_identical(cond_in_obs$estimate_value, "1")

  dropCreatedTables(cdm = cdm)
})
