"""Run with sublevel-flood==0.1, torch, multipers, and gudhi installed."""
import gudhi
import slflood
import torch

points = torch.tensor([[0, 0], [6, 0], [3, 5], [3, 2]], dtype=torch.float64)
values = torch.tensor([0, 0, 0, 1], dtype=torch.float64)
landmarks = torch.tensor([0, 1, 2])
flood = slflood.slflood_bifiltration(
    points, landmarks, values, points_per_edge=4, exact=True, use_triton=False
)

# Sublevel Flood returns bigrades. Restrict its simplicial complex to (t, t/10)
# and use GUDHI for one-parameter persistence over F2.
slice_tree = gudhi.SimplexTree()
for simplex, bigrades in sorted(flood.get_simplices(), key=lambda row: len(row[0])):
    entry = min(max(radius, 10 * level) for radius, level in bigrades)
    slice_tree.insert(simplex, filtration=entry)
print(slice_tree.persistence(homology_coeff_field=2))
