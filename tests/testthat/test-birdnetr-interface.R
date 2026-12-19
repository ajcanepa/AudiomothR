# The two interfaces of birdnetR (0.x and 1.x), with fake functions of
# birdnetR: what AudiomothR sends to each one and how it reads its answers

fake_birdnetr <- function(env = new.env()) {
  record <- function(name) function(...) {
    env[[name]] <- list(...)
    switch(name,
      birdnet_load = structure(list(), class = "fake_model"),
      birdnet_predict = if ("files" %in% names(list(...))) {
        data.frame(input = "a.wav", start_time = c(0, 3), end_time = c(3, 6),
                   species_name = c("Cettia cetti_Ruise\u00f1or Bastardo", "Turdus merula_Mirlo Com\u00fan"),
                   confidence = c(0.82, 0.15), stringsAsFactors = FALSE)
      } else {
        data.frame(species_name = c("Cettia cetti_Ruise\u00f1or Bastardo", "Turdus merula_Mirlo Com\u00fan"),
                   confidence = c(0.3, 0.9), stringsAsFactors = FALSE)
      },
      birdnet_list_species = c("Cettia cetti_Ruise\u00f1or Bastardo", "Turdus merula_Mirlo Com\u00fan", ""),
      birdnet_model_tflite = , birdnet_model_meta = list(),
      predict_species_from_audio_file = data.frame(start = 0, end = 3, scientific_name = "Cettia cetti",
                                                   common_name = "x", confidence = 0.82),
      predict_species_at_location_and_time = data.frame(label = "Cettia cetti_x", confidence = 0.3),
      labels_path = {
        f <- tempfile(fileext = ".txt")
        writeLines(c("Cettia cetti_Cetti's Warbler", ""), f, useBytes = TRUE)
        f
      })
  }
  function(name) record(name)
}

test_that("birdnetR 1.x: load, predict, location scores and labels", {
  env <- new.env()
  local_mocked_bindings(birdnetr_v1 = function() TRUE, bnr = fake_birdnetr(env), parallel_cores = function() 4L)

  model <- AudiomothR:::bn_load_model("v2.4", "es", 7)
  expect_equal(env$birdnet_load[c("type", "version", "backend", "language")],
               list(type = "acoustic", version = "2.4", backend = "tf", language = "es"))
  expect_equal(attr(model, "AudiomothR_workers"), 4L)   # no more workers than cores

  p <- AudiomothR:::bn_predict(model, "a.wav", 0.1, 1.5, 1.25, c("Cettia cetti_Ruise\u00f1or Bastardo"))
  args <- env$birdnet_predict
  expect_true("top_k" %in% names(args))
  expect_null(args$top_k)   # every species above the threshold, not only 5 per window
  expect_equal(args[c("files", "min_confidence", "overlap", "sigmoid_sensitivity", "n_workers")],
               list(files = "a.wav", min_confidence = 0.1, overlap = 1.5, sigmoid_sensitivity = 1.25, n_workers = 4L))
  expect_equal(args$species_list, "Cettia cetti_Ruise\u00f1or Bastardo")
  expect_equal(names(p), c("start", "end", "scientific_name", "confidence"))
  expect_equal(p$scientific_name, c("Cettia cetti", "Turdus merula"))
  expect_equal(p$end, c(3, 6))

  AudiomothR:::bn_load_meta("v2.4", "es")
  expect_equal(env$birdnet_load$type, "geo")
  s <- AudiomothR:::bn_location_scores(list(), 41, -3, 20, 0.001)
  expect_identical(env$birdnet_predict$week, 20L)
  expect_equal(env$birdnet_predict[c("latitude", "longitude", "min_confidence")],
               list(latitude = 41, longitude = -3, min_confidence = 0.001))
  expect_equal(names(s), c("label", "confidence"))
  expect_equal(s$label[1], "Cettia cetti_Ruise\u00f1or Bastardo")

  l <- AudiomothR:::bn_labels(model, "es")
  expect_equal(l$scientific_name, c("Cettia cetti", "Turdus merula"))
  expect_equal(l$common_name[2], "Mirlo Com\u00fan")
})

test_that("birdnetR 0.x: the functions and arguments of 0.3.2", {
  env <- new.env()
  local_mocked_bindings(birdnetr_v1 = function() FALSE, bnr = fake_birdnetr(env))
  AudiomothR:::bn_load_model("v2.4", "en_us", 3)
  expect_equal(env$birdnet_model_tflite, list(version = "v2.4", language = "en_us", tflite_num_threads = 3L))
  p <- AudiomothR:::bn_predict(list(), "a.wav", 0.1, 0, 1, NULL)
  expect_equal(env$predict_species_from_audio_file$chunk_overlap_s, 0)
  expect_false(env$predict_species_from_audio_file$keep_empty)
  expect_equal(p$scientific_name, "Cettia cetti")
  expect_equal(AudiomothR:::bn_labels(list(), "en_us")$common_name, "Cetti's Warbler")
})

test_that("Polish is refused only with birdnetR 0.x", {
  local_mocked_bindings(birdnetr_v1 = function() FALSE)
  expect_error(AudiomothR:::check_language("pl"), "Polish")
  local_mocked_bindings(birdnetr_v1 = function() TRUE)
  expect_equal(AudiomothR:::check_language("pl"), "pl")
})

test_that("the model is downloaded by AudiomothR only with birdnetR 0.x", {
  downloads <- 0
  local_mocked_bindings(ensure_birdnet_model = function(...) downloads <<- downloads + 1,
                        bn_start_python = function() invisible())
  local_mocked_bindings(birdnetr_v1 = function() TRUE)
  suppressMessages(AudiomothR:::bn_prepare("v2.4"))
  expect_equal(downloads, 0)
  local_mocked_bindings(birdnetr_v1 = function() FALSE)
  suppressMessages(AudiomothR:::bn_prepare("v2.4"))
  expect_equal(downloads, 1)
  expect_match(AudiomothR:::birdnet_model_dir(v1 = TRUE), "birdnet[/\\\\]acoustic-models[/\\\\]v2.4[/\\\\]tf$")
})

test_that("the installed birdnetR has one of the two interfaces", {
  exports <- getNamespaceExports(asNamespace("birdnetR"))
  expect_true(all(c("birdnet_load", "birdnet_predict", "birdnet_list_species") %in% exports) ||
                all(c("birdnet_model_tflite", "predict_species_from_audio_file", "labels_path") %in% exports))
})
