# Pipeline configuration and shared helpers for usfs-az-geo. Every script in
# scripts/ sources this file first, then calls check_pipeline_config().
# Assumes the working directory is the project root.

# ── Run log (SCIENCE_PRINCIPLES.md, execution model) ─────────────────────────

#' Start an on-disk run log and return a logging function.
#' The log lives in logs/run/ (gitignored). Call this as a script's first act.
start_run_log <- function(script_name) {
  dir.create("logs/run", recursive = TRUE, showWarnings = FALSE)
  path <- file.path(
    "logs/run",
    sprintf("%s_%s.log", script_name, format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC"))
  )
  log_fn <- function(...) {
    line <- sprintf("%s %s", format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), paste0(...))
    cat(line, "\n", file = path, append = TRUE, sep = "")
    message(line)
    invisible(line)
  }
  # The code version is fixed when the run starts. A script that rewrites
  # tracked files (04 writes config/aois/) would otherwise stamp its own
  # outputs "-dirty". write_meta() uses this value.
  version <- git_commit()
  options(usfsaz.pipeline_version = version)
  log_fn("START ", script_name, " | commit ", version)
  attr(log_fn, "path") <- path
  log_fn
}

# ── Configuration ────────────────────────────────────────────────────────────

#' Read .env (if present) into the environment. Values already set in the
#' environment win, so a CI or shell setting is not overridden.
load_env <- function(path = ".env") {
  if (!file.exists(path)) return(invisible(FALSE))
  lines <- readLines(path, warn = FALSE)
  lines <- trimws(lines[grepl("^\\s*[A-Za-z_][A-Za-z0-9_]*\\s*=", lines)])
  for (ln in lines) {
    key <- trimws(sub("=.*$", "", ln))
    val <- trimws(sub("\\s+#.*$", "", sub("^[^=]*=", "", ln)))
    if (!nzchar(Sys.getenv(key))) do.call(Sys.setenv, stats::setNames(list(val), key))
  }
  invisible(TRUE)
}

read_project_config <- function() yaml::read_yaml("config/project.yaml")

#' Return one source's entry from registry/datasets.yaml. Fetch code takes
#' every endpoint from here.
registry_get <- function(source) {
  reg <- yaml::read_yaml("registry/datasets.yaml")$sources
  if (!source %in% names(reg)) {
    stop("Source '", source, "' is not in registry/datasets.yaml. Known: ",
         paste(names(reg), collapse = ", "), call. = FALSE)
  }
  entry <- reg[[source]]
  if (!identical(entry$status, "verified")) {
    stop("Registry source '", source, "' has status '", entry$status,
         "'. Re-test the endpoint and update the registry before fetching.", call. = FALSE)
  }
  entry
}

# ── Paths ────────────────────────────────────────────────────────────────────

#' Cache directory for a source and AOI under data/raw (a symlink into
#' USFSAZ_DATA_DIR). Relative path; created if absent.
cache_dir <- function(source, aoi, stage = c("raw", "extracted", "processed")) {
  stage <- match.arg(stage)
  d <- file.path("data", stage, source, aoi)
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  d
}

# ── Provenance (SCIENCE_PRINCIPLES_PIPELINES.md, output metadata) ────────────

git_commit <- function() {
  h <- tryCatch(system("git rev-parse --short HEAD", intern = TRUE, ignore.stderr = TRUE),
                error = function(e) character(0), warning = function(w) character(0))
  if (length(h) == 0) return("uncommitted")
  dirty <- length(system("git status --porcelain --untracked-files=no", intern = TRUE)) > 0
  if (dirty) paste0(h, "-dirty") else h
}

#' Write sessionInfo() to outputs/session_info.txt (gitignored; required with
#' every output set).
write_session_info <- function(path = "outputs/session_info.txt") {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  writeLines(utils::capture.output(utils::sessionInfo()), path)
  path
}

#' Write the companion <output>.meta.json with the lab's required fields,
#' plus optional project fields in `extra`.
write_meta <- function(output_path, input_sources, notes = "", extra = list()) {
  if (!is.character(notes) || length(notes) != 1) stop("notes must be a single string (may be empty).")
  meta <- c(
    list(
      output_file      = basename(output_path),
      run_datetime_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
      pipeline_version = getOption("usfsaz.pipeline_version", git_commit()),
      input_sources    = as.list(input_sources),
      r_session_info   = write_session_info(),
      notes            = notes
    ),
    extra
  )
  meta_path <- paste0(tools::file_path_sans_ext(output_path), ".meta.json")
  jsonlite::write_json(meta, meta_path, auto_unbox = TRUE, pretty = TRUE)
  meta_path
}

# ── Disk space guard ─────────────────────────────────────────────────────────

#' Free space (GiB) on the volume holding the data store.
free_gib <- function(path = "data/raw") {
  out <- system2("df", c("-k", shQuote(normalizePath(path))), stdout = TRUE)
  kb <- as.numeric(strsplit(trimws(out[length(out)]), "\\s+")[[1]][4])
  kb / 1024^2
}

# ── check_pipeline_config() ──────────────────────────────────────────────────

#' Check the project configuration. Returns TRUE invisibly if all hard checks
#' pass. Stops on a hard failure and warns, without suppressing, on soft issues.
check_pipeline_config <- function() {
  load_env()
  problems <- character(0)
  ok <- function(msg) message("[ok]   ", msg)
  bad <- function(msg) { message("[FAIL] ", msg); problems <<- c(problems, msg) }

  for (f in c("CLAUDE.md", "SCIENCE_PRINCIPLES.md", "SCIENCE_PRINCIPLES_PIPELINES.md",
              "registry/datasets.yaml", "config/project.yaml", "config/forests.yaml")) {
    if (file.exists(f)) ok(paste("present:", f)) else bad(paste("missing:", f))
  }

  data_dir <- Sys.getenv("USFSAZ_DATA_DIR")
  if (!nzchar(data_dir)) {
    bad("USFSAZ_DATA_DIR is not set (copy .env.example to .env)")
  } else {
    data_dir <- normalizePath(path.expand(data_dir), mustWork = FALSE)
    for (stage in c("raw", "extracted", "processed")) {
      link <- file.path("data", stage)
      target <- file.path(data_dir, stage)
      if (!dir.exists(link)) {
        bad(paste0(link, " does not exist (expected a symlink to ", target, ")"))
      } else if (normalizePath(link) != normalizePath(target, mustWork = FALSE)) {
        bad(paste0(link, " resolves to ", normalizePath(link), ", not ", target))
      } else ok(paste0(link, " -> ", target))
    }
  }

  cfg <- tryCatch(read_project_config(), error = function(e) NULL)
  if (!is.null(cfg)) {
    crs_ok <- tryCatch(!is.na(sf::st_crs(cfg$analysis_crs)), error = function(e) FALSE)
    if (crs_ok) ok(paste("analysis CRS:", cfg$analysis_crs)) else bad(paste("invalid analysis_crs:", cfg$analysis_crs))
    if (dir.exists("data/raw")) {
      g <- free_gib("data/raw")
      if (g < cfg$min_free_gib) {
        warning(sprintf("Free space on the data volume is %.1f GiB, below the %s GiB threshold set by the PI.",
                        g, cfg$min_free_gib), call. = FALSE)
      } else ok(sprintf("free space on data volume: %.1f GiB (threshold %s GiB)", g, cfg$min_free_gib))
    }
  }

  reg <- tryCatch(yaml::read_yaml("registry/datasets.yaml")$sources, error = function(e) NULL)
  if (!is.null(reg)) {
    for (s in names(reg)) {
      msg <- sprintf("registry %-21s status=%s, usable=%s, last_checked=%s, fetch=%s",
                     s, reg[[s]]$status, reg[[s]]$usable %||% "unset", reg[[s]]$last_checked,
                     reg[[s]]$fetch_status)
      if (identical(reg[[s]]$status, "verified")) ok(msg) else warning(msg, call. = FALSE)
    }
  }

  # Committed products (PI, 2026-12-04): the pre-commit hook enforces the
  # limits at commit time. Here, check that the hook is installed and that
  # nothing already tracked breaks the limits.
  hooks <- suppressWarnings(system2("git", c("config", "--get", "core.hooksPath"), stdout = TRUE, stderr = FALSE))
  if (identical(hooks, ".githooks")) ok("pre-commit hook installed (core.hooksPath = .githooks)") else
    warning("Pre-commit size and type checks are not installed. Run: git config core.hooksPath .githooks", call. = FALSE)
  tracked <- suppressWarnings(system2("git", c("ls-files"), stdout = TRUE, stderr = FALSE))
  if (length(tracked) && !is.null(cfg$max_file_mb)) {
    tsz <- file.size(tracked) / 1024^2
    over <- tracked[!is.na(tsz) & tsz > cfg$max_file_mb]
    if (length(over)) bad(paste0("tracked file(s) over ", cfg$max_file_mb, " MB: ", paste(over, collapse = ", ")))
    else ok(sprintf("no tracked file over %s MB (largest %.2f MB)", cfg$max_file_mb, max(tsz, na.rm = TRUE)))
    never <- tracked[grepl("^data/(raw|extracted|processed)(/|$)|\\.(tif|tiff|gpkg|las|laz)$", tracked, ignore.case = TRUE)]
    if (length(never)) bad(paste0("tracked data, raster, geopackage or point-cloud file(s): ", paste(never, collapse = ", ")))
  }

  if (length(problems)) stop("check_pipeline_config() found ", length(problems), " problem(s).", call. = FALSE)
  invisible(TRUE)
}
