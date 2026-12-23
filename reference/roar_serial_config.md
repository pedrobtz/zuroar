# Send bitmaps to mirai workers

A 32-bit bitmap travels to `mirai` daemons with no configuration: R's
own serialisation writes it in the portable format. The configuration
`roar_serial_config()` returns, for `mirai::daemons(serial = )`, is
needed for the 64-bit class, which is an external pointer; it is
harmless for 32-bit bitmaps, and only the bitmaps actually sent are
serialised. Pass it as
`mirai::daemons(2, serial = roar_serial_config())`.

## Usage

``` r
roar_serial_config()
```

## Value

A serialisation configuration from
[`mirai::serial_config()`](https://nanonext.r-lib.org/reference/serial_config.html):
a list whose first element is the classes it handles, `"zuroar"` and
`"zuroar64"`, followed by their writers and readers. It is an error of
class `zuroar_error` when `mirai` is not installed.

## Examples

``` r
if (requireNamespace("mirai", quietly = TRUE)) {
  cfg <- roar_serial_config()
  cfg[[1]]
}
#> [1] "zuroar"   "zuroar64"
```
