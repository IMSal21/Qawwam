"""Writes every farm model to App/Farm/Art as .fam files, and prints their triangle counts."""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from art import all_assets  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "App", "Farm", "Art")

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else OUT
    os.makedirs(out, exist_ok=True)
    total = 0
    for name, mesh in all_assets().items():
        mesh.write(os.path.join(out, f"{name}.fam"))
        total += os.path.getsize(os.path.join(out, f"{name}.fam"))
        print(f"{name:28s} {mesh.triangle_count():6d} triangles {len(mesh.groups):3d} colours")
    print(f"{total / 1024:.0f} KB in all")
