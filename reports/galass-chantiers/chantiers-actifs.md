# Papa 04:59 Africa/Dakar — Serena F4-30 OK · Forge + emu en vol

## Décisions qui t’attendent
1. **GO essai 5 Artemis** — après Nix staging + OK
2. **GO merge** (interdit tant que FullRun-complets ; #19 incluse)
3. **Golden carte F4-30** — seulement si Forge le demande

## Figé / CLOSED
| Job | Tip | État |
|---|---|---|
| SOS | — | PAUSE |
| 4 goldens | `0c7a0cf` | Option A OK |
| Carte GPS | `83587a2` | CLOSED |
| **Serena F4-30** | **`8888a83`** | **SUCCESS** 46226382006 · F4-21 rewrite + F4-30* + carry `got:build` |
| PHPUnit #19 | — | vert · pas de merge |

## En vol
| Job | Run | Tip | Notes |
|---|---|---|---|
| Forge F4-30 | [46227125599](https://github.com/LordThiouk/lifeos-ci/actions/runs/46227125599) | `8888a83` | code+tests · ISATool tick 30…30.4 |
| Forge emu virtualscene | [46226600080](https://github.com/LordThiouk/lifeos-ci/actions/runs/46226600080) | `581574c` | relance sans isa_path |

## Fails traités
| Job | Run | Cause | Action |
|---|---|---|---|
| Forge emu #1 | 46226381875 | PF code 2 | relance 46226600080 sans isa_path |

## Hors
Artemis · merge · deploy · SOS v1/v2 · backend Nix
