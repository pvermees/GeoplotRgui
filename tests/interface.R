# Runs every function in the interface on its example data, like the GUI does
gui <- asNamespace("GeoplotRgui")
interface <- gui$makeInterface()
schema <- interface$getSchema()

isColumn <- function(key) {
  type <- schema$types[[schema$params[[key]]$type]]
  !is.null(type) && type$kind == "column"
}

exampleArgs <- function(fname) {
  fun <- schema$functions[[fname]]
  args <- lapply(fun$params, function(key) {
    data <- schema$params[[key]]$data
    if (is.logical(data)) data else schema$data[[data]]
  })
  for (group in fun$optiongroups) {
    for (id in names(schema$optiongroups[[group]])) {
      option <- schema$optiongroups[[group]][[id]]
      args[[id]] <- if (is.null(option$initial)) schema$data[[option$data]] else option$initial
    }
  }
  args
}

# analysis types (LDA, QDA, ...) of a function
analyses <- function(fname) {
  key <- schema$functions[[fname]]$params$type
  if (is.null(key)) list(NULL) else as.list(schema$types[[key]]$values)
}

grDevices::pdf(NULL)

stopifnot(setequal(names(schema$functions), unlist(schema$functiongroups)),
          setequal(names(schema$functions), setdiff(names(interface), "getSchema")))

for (fname in names(schema$functions)) {
  params <- schema$functions[[fname]]$params
  columns <- names(Filter(isColumn, params))
  for (type in analyses(fname)) {
    args <- exampleArgs(fname)
    args$type <- type
    n <- unique(lengths(args[columns]))
    if (length(n) != 1) stop(fname, ": example columns have different lengths")
    out <- do.call(interface[[fname]], args)
    # shinylight can only show data frames, matrices and vectors in its table
    if (is.list(out) && !is.data.frame(out)) stop(fname, ": output is not a table")
    if (NROW(out) != n) stop(fname, ": ", n, " samples in, ", NROW(out), " rows out")
  }
  # an empty table should give a helpful message
  args[columns] <- rep(list(list()), length(columns))
  msg <- tryCatch(do.call(interface[[fname]], args), error=conditionMessage)
  stopifnot(identical(msg, "Please enter some data in the input table."))
}

# example data are taken from the right element
for (fname in c("NbNaSr", "TiSiSr", "LuEuSr", "TiZrYSr")) {
  stopifnot(schema$functions[[fname]]$params$Sr == "Sr")
}

# every function, option and choice has a name in every language
www <- system.file("www", "locales", package="GeoplotRgui")
for (lang in list.files(www)) {
  tr <- jsonlite::fromJSON(file.path(www, lang, "app.json"), simplifyVector=FALSE)
  controls <- unique(unlist(lapply(schema$functions, function(f) {
    Filter(function(key) !isColumn(key) && schema$params[[key]]$type != "subheader", f$params)
  })))
  enums <- names(Filter(function(type) type$kind == "enum", schema$types))
  missing <- c(setdiff(names(schema$functions), names(tr$functions)),
               setdiff(controls, names(tr$params)),
               unlist(lapply(setdiff(names(schema$optiongroups), "framework"), function(g) {
                 setdiff(c("@title", names(schema$optiongroups[[g]])), names(tr$optiongroups[[g]]))
               })),
               unlist(lapply(enums, function(type) {
                 setdiff(schema$types[[type]]$values, names(tr$types[[type]]))
               })))
  if (length(missing)) stop(lang, " lacks: ", paste(missing, collapse=", "))
}

invisible(grDevices::dev.off())
cat("All interface tests passed\n")
