# Quest and Lesson Gate Design Rules

## Lesson Gate — Three Response Layers

Every gate MUST implement:

1. **First attempt** — question in world fiction (bridge spirit, market vendor, library owl)
2. **Scaffold** — `hint_*` + optional visual scaffold (`count_objects`, `highlight`, `slow_pace`, `worked_example`)
3. **Explanation** — bilingual `explanation_*` before retry; optional TTS

Never show bare "Wrong!" without teaching.

## Gate FSM

```
ATTEMPT → wrong → SCAFFOLD → EXPLANATION → RETRY
        → correct → REWARD → WORLD_CHANGE
```

## Rewards

Prefer **world state** over stat grind:

- Open bridges, restore gardens, light towers, recruit helpers
- Stars are secondary celebration currency

## Quest Chains

Harbor MVP chain: dock → market → bridge. Each step tied to one gate ID.

## Encounter Tone

Symbolic conflicts only — calm storm sprites, clear fog pests. No HP fail state, no game over for wrong answers.