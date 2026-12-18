# Exporting and importing

Your data stays on the phone until you export it. An export is a single zip of CSV files and images that you can send anywhere the share sheet reaches (AirDrop, Mail, Files) and read straight into R.

## Exporting

![Export, with one changed tree ready to go.](media/10-export.png){width=300px}

Open **Settings › Export Trees**. Choose what to include:

- **Changed**: trees never exported, or edited since they were last exported. Use this for routine exports.
- **All Trees**: every tree on the phone.

**This Export** lists how many trees, branches, labelled leaves and photos will go out, and the collector name. Tap **Export** and pick where to send the zip from the share sheet. The tree counts as exported once the zip has been shared.

Trees are always exported whole: if anything on a tree has changed, the export includes the whole tree with all its branches, leaves and labels. Exporting the same tree again is safe; see [Combining exports in R](#combining-exports-in-r).

## Importing

**Settings › Import Trees…** reads an Ilex export zip, whether from this phone or a colleague's. Trees that aren't already on the phone are added with their branches, leaves, labels and images. Trees already on the phone are left as they are.

Import is also how you restore your data after deleting and reinstalling the app: import your most recent export (with **All Trees**) and the trees, cut-outs and labels come back. Card photos are restored too if **Keep card photos** was on, so the leaves can be cut out again.

## What's in the zip

The zip is named `HollyExport_<collector>_<YYYY-MM-DD_HHMM>.zip`, with the collector's initials and the export time. Inside:

```
trees.csv       one row per tree
branches.csv    one row per sampled branch
leaves.csv      one row per leaf
labels.csv      one row per label on a leaf (long format)
cards.csv       one row per card photo
photos/         tree photos           <tree_id>_<photo_id>.jpg
cards/          straightened cards    <tree_id>_<branch_id>_<photo_id>.jpg
leaves/         leaf cut-outs         <tree_id>_<branch_id>_<leaf_id>.jpg
```

Rules shared by all the files:

- UTF-8 with a byte-order mark and RFC 4180 quoting, so Excel and R both read them correctly.
- Timestamps are ISO 8601 with a time-zone offset; numbers use a `.` decimal point.
- Every row carries `exported_on` and `export_id`, so rows from different exports can be told apart.
- Trees, branches, leaves, labels and photos have permanent identifiers (UUIDs), which never change when a tree is edited or exported again.

### Columns

**trees.csv**: `tree_id`, `tree_label`, `tree_number`, `collector`, `collector_id`, `sex`, `dbh_cm`, `latitude`, `longitude`, `altitude_m`, `horizontal_accuracy_m`, `position_spread_m`, `gps_readings`, `leaves_collected`, `seeds_collected`, `branches_sampled`, `leaves_labelled`, `protocol_id`, `protocol_version`, `created_at`, `updated_at`, `exported_on`, `export_id`, `app_version`, `notes`, `photo_files`.

**branches.csv**: `tree_id`, `tree_label`, `branch_id`, `unit` (N, E, S or W), `compass_heading`, `leaves_labelled`, `notes`, `card_files`, `created_at`, `exported_on`, `export_id`.

**leaves.csv**: `tree_id`, `tree_label`, `branch_id`, `unit`, `leaf_id`, `leaf_number`, `labels`, `area_mm2`, `image_file`, `notes`, `created_at`, `exported_on`, `export_id`, `card_photo_id`, `outline_mm`.

- `labels` is a readable summary such as `mine=2;chewing`.
- `card_photo_id` names the card photo the cut-out came from, and `outline_mm` is the leaf's outline as a JSON list of `[x, y]` points in millimetres on the card. Both are empty for leaves that weren't cut out.

**cards.csv**: `tree_id`, `tree_label`, `branch_id`, `unit`, `card_photo_id`, `card_file`, `pixels_per_mm`, `markers_found`, `leaves_found`, `processed_at`, `processing_note`, `created_at`, `exported_on`, `export_id`. The processing columns are empty for photos that weren't processed, and `card_file` is empty when the photo wasn't kept.

**labels.csv**: `tree_id`, `branch_id`, `leaf_id`, `label_id`, `protocol_id`, `protocol_version`, `key`, `value`, `points`, `source`, `confidence`, `model_version`, `labeled_by`, `created_at`, `verified_by`, `verified_at`, `verdict`, `exported_on`, `export_id`.

- `key` is the label (`none`, `mine`, `mine_opened`, `chewing`, `unsure`) and `value` its count; on-or-off labels have a value of 1.
- `labeled_by` is the collector ID of the phone that made the label.

`cards.csv`, `card_photo_id` and `outline_mm` were added after version 1.0.1. Exports from earlier versions don't have them, and Ilex still imports those exports.

## Combining exports in R

The same tree can appear in several exports, because it is exported again whenever it changes. To combine them, keep the most recent copy of each tree, and keep only the branches, leaves and labels that came in the same export as that copy:

```r
library(tidyverse)

read_all <- function(name) {
  list.files("exports", pattern = paste0("^", name, "\\.csv$"),
             recursive = TRUE, full.names = TRUE) |>
    map(\(f) read_csv(f, col_types = cols(.default = "c"))) |>
    list_rbind()
}

# One row per tree: the latest edit, then the latest export.
trees <- read_all("trees") |>
  arrange(desc(updated_at), desc(exported_on)) |>
  distinct(tree_id, .keep_all = TRUE)

kept <- trees |> select(tree_id, export_id)
leaves <- read_all("leaves") |> semi_join(kept, by = c("tree_id", "export_id"))
labels <- read_all("labels") |> semi_join(kept, by = c("tree_id", "export_id"))

# One row per leaf, one column per label.
leaf_labels <- labels |>
  mutate(value = as.integer(value)) |>
  select(leaf_id, key, value) |>
  pivot_wider(names_from = key, values_from = value, values_fill = 0)
```

This assumes each export has been unzipped into its own folder under `exports/`. The same `semi_join` works for `branches.csv` and `cards.csv`. Dropping rows from older exports also drops anything that was later deleted or renumbered on the phone.
