source("renv/activate.R")
# macOS: install CRAN binaries. Without this renv may try to build sf from
# source, which needs a system GDAL (gdal-config) that this setup does not use.
if (Sys.info()[["sysname"]] == "Darwin") options(pkgType = "binary")
