# External checks for slice endpoints

Run the commands in this directory.

## RIVET

Use RIVET commit [32ce9e8](https://github.com/rivetTDA/rivet/commit/32ce9e80b06353ed24f1e4e24469bdc6968cc52f).

```sh
for dim in 0 1; do
    rivet_console rivet_bifiltration.txt "h${dim}.rivet" -H "$dim" --num_threads 1 -V 0
    rivet_console "h${dim}.rivet" --barcodes rivet_lines.txt -V 0
done
```

The fixture contains a filled triangle and a triangular cycle that never
fills. The three query lines include positive and negative offsets. To compare
against RIVET, use direction `(cosd(angle), sind(angle))` and the intersection
of the line with the nonnegative coordinate axes as the origin. The endpoint
tolerance in the Julia tests accounts for rounding in the RIVET console output.

## Sublevel Flood

Run `python verify_slflood.py` with [sublevel-flood 0.1](https://pypi.org/project/sublevel-flood/0.1/),
multipers 2.6.1, GUDHI 3.13.0, and PyTorch 2.7.1. The first three points are
landmarks, and the last point enters at the upper function level. The checker
runs SLFlood on CPU with its unmasked mode and four samples per edge. It uses
GUDHI to compute the persistence of the restriction to `(t,t/10)` over F₂.
The fixtures allow for Float32 rounding in the official implementation.
