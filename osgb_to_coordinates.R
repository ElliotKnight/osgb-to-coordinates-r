#!/usr/bin/env Rscript

suppressPackageStartupMessages({
  library(readr)
  library(readxl)
  library(writexl)
  library(optparse)
  library(tools)
})


osgb_10km_to_easting_northing <- function(ref) {

  # Converts a 10km OS BNG square reference (e.g., 'NE62') to its
  # South West corner Easting and Northing in metres.
  # Returns a named numeric vector c(easting, northing), or c(NA, NA) on failure.

  grid_origins_km <- list(
    # H Prefix (North Scotland/Isles)
    'HP' = c(400, 1200), 'HT' = c(300, 1100), 'HU' = c(400, 1100),
    'HW' = c(100, 1000), 'HX' = c(200, 1000), 'HY' = c(300, 1000), 'HZ' = c(400, 1000),

    # N Prefix (Scotland)
    'NA' = c(0, 900),   'NB' = c(100, 900), 'NC' = c(200, 900), 'ND' = c(300, 900), 'NE' = c(400, 900),
    'NF' = c(0, 800),   'NG' = c(100, 800), 'NH' = c(200, 800), 'NJ' = c(300, 800), 'NK' = c(400, 800),
    'NL' = c(0, 700),   'NM' = c(100, 700), 'NN' = c(200, 700), 'NO' = c(300, 700), 'NP' = c(400, 700),
    'NQ' = c(0, 600),   'NR' = c(100, 600), 'NS' = c(200, 600), 'NT' = c(300, 600), 'NU' = c(400, 600),
    'NV' = c(0, 500),   'NW' = c(100, 500), 'NX' = c(200, 500), 'NY' = c(300, 500), 'NZ' = c(400, 500),

    # S Prefix (England/Wales/South Scotland)
    'SA' = c(0, 400),   'SB' = c(100, 400), 'SC' = c(200, 400), 'SD' = c(300, 400), 'SE' = c(400, 400),
    'SF' = c(0, 300),   'SG' = c(100, 300), 'SH' = c(200, 300), 'SJ' = c(300, 300), 'SK' = c(400, 300),
    'SL' = c(0, 200),   'SM' = c(100, 200), 'SN' = c(200, 200), 'SO' = c(300, 200), 'SP' = c(400, 200),
    'SQ' = c(0, 100),   'SR' = c(100, 100), 'SS' = c(200, 100), 'ST' = c(300, 100), 'SU' = c(400, 100),
    'SV' = c(0, 0),     'SW' = c(100, 0),   'SX' = c(200, 0),   'SY' = c(300, 0),   'SZ' = c(400, 0),

    # T Prefix (East England)
    'TA' = c(500, 400), 'TB' = c(600, 400),
    'TF' = c(500, 300), 'TG' = c(600, 300),
    'TL' = c(500, 200), 'TM' = c(600, 200),
    'TQ' = c(500, 100), 'TR' = c(600, 100),
    'TV' = c(500, 0),   'TW' = c(600, 0),

    # O Prefix (North East - minimal land)
    'OV' = c(500, 500)
  )

  if (is.na(ref)) return(c(NA_real_, NA_real_))

  ref <- trimws(toupper(as.character(ref)))

  if (nchar(ref) != 4 ||
      !grepl("^[A-Z]{2}", ref) ||
      !grepl("[0-9]{2}$", ref)) {
    return(c(NA_real_, NA_real_))
  }

  prefix <- substr(ref, 1, 2)
  e_digit <- as.integer(substr(ref, 3, 3))
  n_digit <- as.integer(substr(ref, 4, 4))

  if (!(prefix %in% names(grid_origins_km))) return(c(NA_real_, NA_real_))

  base     <- grid_origins_km[[prefix]]
  easting  <- (base[1] * 1000) + (e_digit * 10000)
  northing <- (base[2] * 1000) + (n_digit * 10000)

  c(easting, northing)
}


backup_file <- function(file_path) {
  # Copies the file to a '_backups' folder in the same directory.
  # Does not overwrite an existing backup, preserving the original pre-run state.
  backup_dir  <- file.path(dirname(file_path), "_backups")
  dir.create(backup_dir, showWarnings = FALSE, recursive = TRUE)
  backup_path <- file.path(backup_dir, basename(file_path))
  if (!file.exists(backup_path)) {
    file.copy(file_path, backup_path)
  }
}


process_single_file <- function(file_path, target_column) {

  # Reads a CSV or Excel file, checks for the target header,
  # recalculates coordinate columns, and overwrites the file.
  # Returns TRUE if processed, FALSE if skipped or errored.

  ext <- tolower(file_ext(file_path))

  df <- tryCatch({
    if (ext == "csv") {
      read_csv(file_path, show_col_types = FALSE)
    } else if (ext %in% c("xlsx", "xls")) {
      read_excel(file_path)
    } else {
      return(FALSE)
    }
  }, error = function(e) {
    cat(sprintf("  Error reading %s: %s\n", basename(file_path), conditionMessage(e)))
    NULL
  })

  if (is.null(df)) return(FALSE)

  if (!(target_column %in% names(df))) {
    cat(sprintf("  Skipped (column '%s' not found): %s\n", target_column, basename(file_path)))
    return(FALSE)
  }

  cat(sprintf("Recalculating: %s...\n", basename(file_path)))

  backup_file(file_path)

  # Apply conversion and unpack results into two columns
  coords <- t(sapply(df[[target_column]], osgb_10km_to_easting_northing))

  df$easting_sw_delocated        <- coords[, 1]
  df$northing_sw_delocated       <- coords[, 2]
  df$easting_centroid_delocated  <- df$easting_sw_delocated  + 5000
  df$northing_centroid_delocated <- df$northing_sw_delocated + 5000

  tryCatch({
    if (ext == "csv") {
      write_csv(df, file_path)
    } else {
      write_xlsx(as.data.frame(df), file_path)
    }
    cat(sprintf("  Saved updated coordinates to %s\n", basename(file_path)))
    TRUE
  }, error = function(e) {
    cat(sprintf("  Error saving %s: %s\n", basename(file_path), conditionMessage(e)))
    FALSE
  })
}


main <- function() {
  option_list <- list(
    make_option(
      c("--column"),
      type    = "character",
      default = "10km_location",
      help    = "Header name of the column containing grid references [default: %default]"
    )
  )

  parser <- OptionParser(
    usage       = "%prog [options] folder_path",
    description = "Recursively search a directory and convert OS BNG 10km references to eastings and northings.",
    option_list = option_list
  )

  args          <- parse_args(parser, positional_arguments = 1)
  search_folder <- args$args[1]
  target_column <- args$options$column

  if (!dir.exists(search_folder)) {
    cat(sprintf("Error: The directory '%s' does not exist.\n", search_folder))
    quit(status = 1)
  }

  cat(sprintf("Scanning folder: %s\n", search_folder))
  cat(strrep("-", 50), "\n")

  all_files <- list.files(
    path       = search_folder,
    pattern    = "\\.(csv|xlsx|xls)$",
    recursive  = TRUE,
    full.names = TRUE,
    ignore.case = TRUE
  )

  # Exclude files inside _backups directories
  all_files <- all_files[!grepl("/_backups/", all_files, fixed = TRUE)]

  found_count     <- length(all_files)
  processed_count <- 0L

  for (file_path in all_files) {
    if (isTRUE(process_single_file(file_path, target_column))) {
      processed_count <- processed_count + 1L
    }
  }

  cat(strrep("-", 50), "\n")
  skipped_count <- found_count - processed_count
  cat(sprintf(
    "Scan complete. Found %d spreadsheet(s): %d processed, %d skipped.\n",
    found_count, processed_count, skipped_count
  ))
}


main()
