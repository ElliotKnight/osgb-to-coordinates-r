# OSGB 10km Grid Reference to Coordinates (R)

Converts Ordnance Survey British National Grid (BNG) 10km square references (e.g. `TL13`, `NT27`) into metric easting and northing coordinates. The script recursively scans a folder for CSV and Excel files, locates a specified column of grid references, and writes four coordinate columns back to each file in place.

## Output columns

| Column | Description |
|---|---|
| `easting_sw_delocated` | Easting of the SW corner of the 10km square (metres) |
| `northing_sw_delocated` | Northing of the SW corner of the 10km square (metres) |
| `easting_centroid_delocated` | Easting of the square centroid (SW + 5000 m) |
| `northing_centroid_delocated` | Northing of the square centroid (SW + 5000 m) |

Coordinates are in the OSGB36 / British National Grid projection (EPSG:27700).

## Requirements

R 4.0 or later, with the following packages:

```r
install.packages(c("readr", "readxl", "writexl", "optparse"))
```

## Usage

```bash
Rscript osgb_to_coordinates.R <folder_path> [--column <column_name>]
```

### Arguments

| Argument | Description | Default |
|---|---|---|
| `folder_path` | Root directory to scan recursively | *(required)* |
| `--column` | Name of the column containing 10km grid references | `10km_location` |

### Examples

```bash
# Using the default column name
Rscript osgb_to_coordinates.R /path/to/data

# Specifying a custom column name
Rscript osgb_to_coordinates.R /path/to/data --column grid_ref
```

## Input format

Grid references must be exactly 4 characters: a 2-letter 100km square prefix followed by 2 digits (easting digit then northing digit). Examples: `TL13`, `NT27`, `SU40`, `HY20`.

References that are blank, malformed, or outside the supported grid squares will produce `NA` in the output columns.

## Backups

Before overwriting any file, the script copies the original to a `_backups/` subfolder in the same directory. If a backup already exists it is not overwritten, so the very first version of each file is always preserved.

## Supported file types

- `.csv`
- `.xlsx`
- `.xls`

## Coverage

All 100km BNG squares with land coverage in Great Britain, including mainland Scotland, England, Wales, Orkney, and Shetland. Offshore or non-existent squares return `NA`.
