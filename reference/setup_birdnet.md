# Installs and checks BirdNET

Prepares everything
[`analyze_birdnet()`](https://ajcanepa.github.io/AudiomothR/reference/analyze_birdnet.md)
needs, so that the first analysis does not stop half-way: lets birdnetR
install its Python environment (with uv; nothing has to be installed by
hand on Windows, macOS or Linux), downloads the BirdNET model and loads
it once. It only takes time the first time; afterwards it returns at
once. Running it is optional:
[`analyze_birdnet()`](https://ajcanepa.github.io/AudiomothR/reference/analyze_birdnet.md)
does the same when needed.

## Usage

``` r
setup_birdnet(version = "v2.4", language = default_language())
```

## Arguments

- version:

  Version of the BirdNET model.

- language:

  Language of the common names to check.

## Value

Invisibly, `TRUE` when BirdNET works.

## Details

With birdnetR 1.x the environment has Python 3.11 to 3.13, ONNX Runtime
and LiteRT (about 600 MB), and the Python package 'birdnet' downloads
the model. With birdnetR 0.3.2 it has Python 3.11 and TensorFlow (about
3 GB), and AudiomothR downloads the model itself first, with retries and
an integrity check, because the download of 'birdnet' 0.1.7 fails on
slow connections.

## Examples

``` r
if (FALSE) { # \dontrun{
# Not run: it installs Python, BirdNET and its model (600 MB to 3 GB)
setup_birdnet()
} # }
```
