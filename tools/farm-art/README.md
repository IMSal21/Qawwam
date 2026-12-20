# Farm art

The farm's 3D models are drawn in code here and saved as `.fam` files in `App/Farm/Art`, which the app loads
by art name (`FarmModels`). Every name in `FarmArt.allNames` has a model, plus the plot tiles
(`tile.soil`, `tile.fruit`, `tile.dry`, `tile.unused`) and the island (`ground.rows5`, `ground.rows6`).

- `mesh.py`: a small low-poly mesh builder and the `.fam` writer.
- `art.py`: the art itself: date palms at every stage, wilted and fruiting palms, plot soil, the island, and
  the Najdi well, farmhouse, courtyard, gate and mosque.
- `build.py`: writes every model.

To change the art, edit `art.py`, then run (needs Python 3 and numpy):

```sh
python3 -I tools/farm-art/build.py
```

and commit the changed `.fam` files. CI's farm screenshots show the result. Keep the art names stable: the
logic in `FalahCore` asks for them.
