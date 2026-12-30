#!/usr/bin/env python3
"""Mide el equilibrio entre civilizaciones con `torneo.gd` (docs/diseño/equilibrio.md).

  equilibrio.py lista VUELTAS [SEMILLA] > lista.txt    todas contra todas, cada pareja en los dos lados del mapa (56 partidas por vuelta)
  equilibrio.py resumen res1.jsonl [res2.jsonl ...]    cuánto gana cada una, contra quién y cómo crece
"""
import collections
import itertools
import json
import math
import pathlib
import random
import sys

DATA = pathlib.Path(__file__).resolve().parents[2] / "data" / "civilizations.json"
CIVS = [k for k, v in json.loads(DATA.read_text()).items() if isinstance(v, dict) and "alias" not in v]
AGE, VILLAGERS, TROOPS, WORTH, STOCK, BUILDINGS, GATHERED, MADE, LOST = range(9)  # lo que apunta `torneo.gd`


def games(rounds: int, seed: int) -> None:
    for r in range(rounds):
        pairs = list(itertools.combinations(CIVS, 2))
        random.Random(seed + r).shuffle(pairs)
        for i, (a, b) in enumerate(pairs):
            n = seed * 1000 + r * 50 + i
            print(n, a, b)
            print(n, b, a)


def side_score(game: dict) -> float:
    """1 si gana el primero, 0 si gana el segundo. Sin final, quien lleva al menos un 10 % más de tropas, gente, edificios y edad."""
    if game["winner"] in ("player", "rival"):
        return 1.0 if game["winner"] == "player" else 0.0
    a, b = [x[WORTH] + x[STOCK] * .5 + x[VILLAGERS] * 50 + x[BUILDINGS] * 40 + x[AGE] * 400 for x in game["end"]]
    return 1.0 if a > b * 1.1 else 0.0 if b > a * 1.1 else .5


def summary(files: list) -> None:
    won, against = collections.defaultdict(list), collections.defaultdict(list)
    growth = collections.defaultdict(lambda: collections.defaultdict(list))
    first, ended = [], 0
    for line in (l for f in files for l in open(f)):
        game = json.loads(line)
        (a, b), s = game["civs"], side_score(game)
        first.append(s)
        ended += game["winner"] != ""
        for me, other, mine in ((a, b, s), (b, a, 1 - s)):
            won[me].append(mine)
            against[me, other].append(mine)
        for turn, *looks in game["trace"]:
            for civ, look in zip((a, b), looks):
                growth[turn][civ].append(look)
    mean = lambda v: sum(v) / len(v)
    print(f"{len(first)} partidas, {ended} acabadas; el primer lado gana el {mean(first):.0%}")
    for c in sorted(won, key=lambda c: -mean(won[c])):
        row = "  ".join(f"{o[:3]} {mean(against[c, o]):4.0%}" for o in CIVS if against.get((c, o)))
        print(f"{c:11}{mean(won[c]):5.0%} ±{math.sqrt(.25 / len(won[c])):.0%}   {row}")
    for name, i in (("edad", AGE), ("aldeanos", VILLAGERS), ("tropas", WORTH), ("recogido", GATHERED)):
        print(f"\n{name:10}" + "".join(f"{c[:8]:>10}" for c in CIVS))
        for turn in (40, 80, 120, 160, 200):
            if all(growth[turn][c] for c in CIVS):
                print(f"turno {turn:<4}" + "".join(f"{mean([x[i] for x in growth[turn][c]]):10.1f}" for c in CIVS))


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "lista":
        games(int(sys.argv[2]), int(sys.argv[3]) if len(sys.argv) > 3 else 1)
    elif len(sys.argv) > 2 and sys.argv[1] == "resumen":
        summary(sys.argv[2:])
    else:
        print(__doc__)
